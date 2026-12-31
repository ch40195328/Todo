import Foundation
import Observation

/// S-05 Task editor, new and edit. TSD BT 8.4, iteration 2 subset (no expired variant). Computed
/// display text is in `TaskEditorViewModel+Display`, the edit-mode action list in `+Actions`, error
/// wording in `TaskEditorMessages`, fixed copy in `+Copy`, the pure load, save and action steps in
/// `+Loading` and `+Actions`. Every write to the `private(set)` state stays in this file (Swift scopes
/// `private(set)` to the file).
@MainActor
@Observable
final class TaskEditorViewModel {
    /// Changes once, from `.edit` to `.expired`, when the task expires while the sheet is open (BT AC-48).
    private(set) var mode: TaskEditorMode

    // MARK: Draft fields (never cleared on a thrown error, AC-20)

    var title: String = "" {
        didSet { if titleMessage != nil, title != oldValue { titleMessage = nil } }
    }
    private(set) var effort: Effort = .default
    private(set) var deadlineKind: DeadlineKind = .someday
    /// No day preselected in new mode (D-15 A).
    private(set) var deadlineDay: CalendarDay? = nil
    private(set) var bucketID: BucketID? = nil
    /// Shown only when no bucket exists, prefilled `Bucket.inboxName` (AC-30).
    var newBucketName: String = "" {
        didSet { if bucketNameMessage != nil, newBucketName != oldValue { bucketNameMessage = nil } }
    }
    private(set) var isNewBucketNameShown = false

    // MARK: Screen state

    /// Today from the snapshot; days before it are unavailable (AC-24).
    private(set) var calendarLowerBound: CalendarDay? = nil
    private(set) var bucketOptions: [BucketOption] = []
    var isDeadlineSectionExpanded = false
    /// "Add a title to save." / "Titles can be up to 120 characters."
    private(set) var titleMessage: String? = nil
    /// "Pick a date for a Firm or Soft deadline." / "Pick today or a later date."
    private(set) var deadlineMessage: String? = nil
    /// The S-09 messages, for the inline bucket name.
    private(set) var bucketNameMessage: String? = nil
    private(set) var isSaving = false
    /// O-7; set by `cancel()` when there are unsaved changes.
    private(set) var discardPrompt: DiscardPrompt? = nil
    /// O-5 text variant: "Couldn't save" / "Your changes are still here. Try again." ("Try Again", "OK").
    private(set) var alert: SaveErrorAlert? = nil
    /// Set when the sheet should close.
    private(set) var didClose = false
    /// Posted by the View as the sheet closes after a save: "Call bank, moved to Home" (BT UX 4).
    private(set) var closeAnnouncement: String? = nil
    /// Where the saved task sits (edit mode); drives `actions` (BT TSD 8.4).
    private(set) var placement: SprintPlacement? = nil
    /// Expired mode (EX TSD 8.3): the saved task with its bucket name and its overdue age, from the
    /// latest snapshot; they drive `expiredDetails`. Nil outside `.expired`.
    private(set) var expiredTask: PlacedTask? = nil
    private(set) var overdue: OverdueAge? = nil
    /// Expired mode: S-11 is pushed inside the sheet ("Extend…").
    var isExtendPresented = false
    /// The edit-mode command O-5 "Try Again" repeats; nil repeats the save.
    @ObservationIgnored private var pendingCommand: EditorCommand? = nil

    /// The values the editor opened with (defaults in new mode, the saved task in edit mode);
    /// nil in edit mode until the task has loaded. Drives `hasUnsavedChanges`.
    private(set) var baseline: TaskEditorFields? = nil

    private let interactor: any TaskEditorInteractor
    /// Formats the dates; tests pass en_GB.
    let locale: Locale

    init(interactor: any TaskEditorInteractor, mode: TaskEditorMode, locale: Locale = .autoupdatingCurrent) {
        self.interactor = interactor
        self.mode = mode
        self.locale = locale
        if case .new = mode { baseline = currentFields }
    }

    /// Follows `newTaskContextUpdates(origin:)` (new) or `taskEditorUpdates(for:)` (edit and expired).
    /// A nil snapshot (task gone) closes the sheet; so does a snapshot that is no longer expired while in
    /// `.expired` (extended), without O-7 (EX TSD 8.3).
    func load() async {
        if case .new(let origin) = mode {
            for await context in interactor.newTaskContextUpdates(origin: origin) {
                apply(context)
            }
            return
        }
        guard let taskID = editedTaskID else { return }
        for await snapshot in interactor.taskEditorUpdates(for: taskID) {
            guard let snapshot, !(isExpiredMode && !snapshot.isExpired) else { didClose = true; return }
            apply(snapshot)
        }
    }

    // MARK: Expired mode (EX TSD 8.3; BT TSD 8.4). Track B.

    /// The switch in place (BT AC-48, EX AC-48): mode `.edit` -> `.expired`; `title` and `effort` keep the
    /// typed values; `deadlineKind`, `deadlineDay`, `bucketID` reset to the saved values; the deadline
    /// section collapses; no announcement. Called from `apply(_:)` when a snapshot has `isExpired == true`.
    /// An O-5 or O-7 showing stays. Not a data change (EX AC-47).
    func switchToExpired(with snapshot: TaskEditorSnapshot) {
        if case .edit(let taskID) = mode { mode = .expired(taskID) }
        let saved = TaskEditorFields(task: snapshot.placedTask.task)
        (deadlineKind, deadlineDay, bucketID) = (saved.deadlineKind, saved.deadlineDay, saved.bucketID)
        var reset = baseline ?? saved
        (reset.deadlineKind, reset.deadlineDay, reset.bucketID) = (saved.deadlineKind, saved.deadlineDay, saved.bucketID)
        baseline = reset
        isDeadlineSectionExpanded = false
        deadlineMessage = nil
        expiredTask = snapshot.placedTask
        overdue = snapshot.overdue
    }

    /// `ExtendHost.beforeApply` for the pushed S-11: saves unsaved title and effort edits first; a
    /// `TaskValidationError` sets the inline message and a `PersistenceError` shows O-5, and both are
    /// rethrown so nothing is extended (EX TSD 8.4, 13 item 1).
    func saveBeforeExtend() async throws {
        pendingCommand = nil
        guard hasUnsavedChanges else { return }
        if let error = await attemptPersist() { throw error }
    }

    /// "Extend…": pushes S-11 (`isExtendPresented`).
    func openExtend() {
        guard isExpiredMode else { return }
        isExtendPresented = true
    }

    /// `ExtendHost.finish` for the pushed S-11: closes the S-12 sheet without O-7.
    func extendFinished() {
        isExtendPresented = false
        didClose = true
    }

    func selectEffort(_ effort: Effort) {
        self.effort = effort
    }

    /// `.someday` clears `deadlineDay` (AC-10, AC-11).
    func selectDeadlineKind(_ kind: DeadlineKind) {
        deadlineKind = kind
        if kind == .someday { deadlineDay = nil }
        deadlineMessage = nil
    }

    /// Ignored for Someday and for days before `calendarLowerBound` (AC-24).
    func selectDeadlineDay(_ day: CalendarDay) {
        guard deadlineKind != .someday else { return }
        if let calendarLowerBound, day < calendarLowerBound { return }
        deadlineDay = day
        deadlineMessage = nil
    }

    func selectBucket(_ bucketID: BucketID) {
        self.bucketID = bucketID
    }

    /// The Deadline chip toggles the inline section.
    func toggleDeadlineSection() {
        isDeadlineSectionExpanded.toggle()
    }

    /// "Save" or the return key: create (new) or update (edit); closes on success.
    func save() async {
        guard !isSaving else { return }
        pendingCommand = nil
        guard await persistFields() else { return }
        closeAnnouncement = movedAnnouncement
        didClose = true
    }

    /// An edit-mode button (BT TSD 8.4, APP-FLOW S-05 item 5): unsaved field edits are saved first
    /// (`saveBeforeAction`); if that fails the action does not run. Then the action applies and the
    /// sheet closes. A write failure shows O-5 "Nothing was changed. Try again."; "Try Again" repeats it.
    func run(_ command: EditorCommand) async {
        guard !isNewTask, let taskID = editedTaskID, !isSaving else { return }
        pendingCommand = command
        guard await saveBeforeAction() else { return }
        isSaving = true
        defer { isSaving = false }
        switch await Self.perform(command, taskID: taskID, on: interactor) {
        case .applied, .notApplicable:
            pendingCommand = nil
            didClose = true
        case .writeFailed:
            alert = SaveErrorAlert(title: saveErrorTitle, message: actionErrorMessage)
        }
    }

    /// Writes the fields when they differ from the saved values; true when nothing stands in the way.
    func saveBeforeAction() async -> Bool {
        hasUnsavedChanges ? await persistFields() : true
    }

    /// O-5 "Try Again": repeats the failed command, or the save with the same draft.
    func retryAfterAlert() async {
        alert = nil
        if let pendingCommand {
            await run(pendingCommand)
        } else {
            await save()
        }
    }

    /// O-5 "OK": every field keeps its value (AC-20).
    func dismissAlert() {
        alert = nil
        pendingCommand = nil
    }

    /// "Cancel" or swipe down: closes at once without changes, otherwise shows O-7.
    func cancel() {
        if hasUnsavedChanges {
            discardPrompt = isNewTask ? .newTask : .editTask
        } else {
            didClose = true
        }
    }

    /// O-7 "Discard" / "Discard Changes".
    func confirmDiscard() {
        discardPrompt = nil
        didClose = true
    }

    /// O-7 "Keep Editing".
    func keepEditing() {
        discardPrompt = nil
    }

    // MARK: - Private

    /// Create (new) or update (edit, expired) with the current fields; false with the message or O-5 shown.
    private func persistFields() async -> Bool {
        await attemptPersist() == nil
    }

    /// As `persistFields()`, returning the thrown error (nil on success) for `saveBeforeExtend()`.
    private func attemptPersist() async -> (any Error)? {
        (titleMessage, deadlineMessage, bucketNameMessage) = (nil, nil, nil)
        isSaving = true
        defer { isSaving = false }
        do {
            let inlineName = isNewBucketNameShown ? newBucketName : nil
            try await Self.submit(currentFields, inlineBucketName: inlineName, mode: mode, to: interactor)
            return nil
        } catch {
            switch Self.saveFailure(for: error) {
            case .validation(let messages): show(messages)
            case .bucketName(let message): bucketNameMessage = message
            case .taskGone: didClose = true
            case .writeFailed: alert = SaveErrorAlert(title: saveErrorTitle, message: saveErrorMessage)
            }
            return error
        }
    }

    /// New mode: the calendar limit follows today; the default bucket fills an empty or vanished choice.
    private func apply(_ context: NewTaskContext) {
        calendarLowerBound = context.today
        bucketOptions = Self.bucketOptions(for: context.buckets)
        let nextBucketID = Self.bucketID(keeping: bucketID, in: context)
        if nextBucketID != bucketID {
            if baseline?.bucketID == bucketID { baseline?.bucketID = nextBucketID }
            bucketID = nextBucketID
        }
        let needsInlineBucket = context.defaultBucketID == nil
        if needsInlineBucket, !isNewBucketNameShown {
            newBucketName = Bucket.inboxName
            baseline?.newBucketName = Bucket.inboxName
        }
        isNewBucketNameShown = needsInlineBucket
    }

    /// Edit and expired modes: the fields load once from the saved task; later snapshots refresh only the
    /// calendar limit, the bucket names and the expired rows, so typed values are never overwritten. An
    /// expired snapshot in `.edit` switches in place (BT AC-48, EX AC-48).
    private func apply(_ snapshot: TaskEditorSnapshot) {
        calendarLowerBound = snapshot.today
        bucketOptions = Self.bucketOptions(for: snapshot.buckets)
        if placement != snapshot.placedTask.placement { placement = snapshot.placedTask.placement }
        if baseline == nil {
            let saved = TaskEditorFields(task: snapshot.placedTask.task)
            (title, effort, deadlineKind) = (saved.title, saved.effort, saved.deadlineKind)
            (deadlineDay, bucketID) = (saved.deadlineDay, saved.bucketID)
            baseline = saved
        }
        guard snapshot.isExpired else { return }
        if isExpiredMode {
            if expiredTask != snapshot.placedTask { expiredTask = snapshot.placedTask }
            if overdue != snapshot.overdue { overdue = snapshot.overdue }
        } else {
            switchToExpired(with: snapshot)
        }
    }

    /// A missing date also opens the deadline section on the calendar (AC-9).
    private func show(_ messages: TaskEditorMessages) {
        titleMessage = messages.title
        deadlineMessage = messages.deadline
        if messages.deadline != nil { isDeadlineSectionExpanded = true }
    }
}
