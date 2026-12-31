import Foundation
import Observation

/// S-05 Task editor, new and edit, from My Buckets. TSD BT 8.4, iteration 1 subset (no edit-mode
/// actions, no expired variant, no offer). Computed display text is in `TaskEditorViewModel+Display`,
/// error wording in `+Messages`, fixed copy in `+Copy`.
@MainActor
@Observable
final class TaskEditorViewModel {
    let mode: TaskEditorMode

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
        if case .new = mode {
            baseline = currentFields
        }
    }

    /// Follows `newTaskContextUpdates(origin:)` (new) or `taskEditorUpdates(for:)` (edit).
    /// A nil edit snapshot (task gone) closes the sheet.
    func load() async {
        switch mode {
        case .new(let origin):
            for await context in interactor.newTaskContextUpdates(origin: origin) {
                apply(context)
            }
        case .edit(let taskID):
            for await snapshot in interactor.taskEditorUpdates(for: taskID) {
                guard let snapshot else {
                    didClose = true
                    return
                }
                apply(snapshot)
            }
        }
    }

    func selectEffort(_ effort: Effort) {
        self.effort = effort
    }

    /// `.someday` clears `deadlineDay` (AC-10, AC-11).
    func selectDeadlineKind(_ kind: DeadlineKind) {
        deadlineKind = kind
        if kind == .someday {
            deadlineDay = nil
        }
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
        titleMessage = nil
        deadlineMessage = nil
        bucketNameMessage = nil
        isSaving = true
        defer { isSaving = false }
        do {
            try await submit()
            didClose = true
        } catch let error as TaskValidationError {
            show(error)
        } catch let error as BucketNameError {
            bucketNameMessage = BucketNameMessage.text(for: error)
        } catch TaskActionError.taskNotFound {
            didClose = true
        } catch {
            alert = SaveErrorAlert(title: saveErrorTitle, message: saveErrorMessage)
        }
    }

    /// O-5 "Try Again": repeats the save with the same draft.
    func retryAfterAlert() async {
        alert = nil
        await save()
    }

    /// O-5 "OK": every field keeps its value (AC-20).
    func dismissAlert() {
        alert = nil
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

    /// New mode: the calendar limit follows today; the default bucket fills an empty or vanished choice.
    private func apply(_ context: NewTaskContext) {
        calendarLowerBound = context.today
        bucketOptions = context.buckets.map { BucketOption(id: $0.id, name: $0.name) }
        let isChoiceValid = bucketID.map { id in context.buckets.contains { $0.id == id } } ?? false
        if !isChoiceValid {
            let wasUntouched = baseline?.bucketID == bucketID
            bucketID = context.defaultBucketID
            if wasUntouched { baseline?.bucketID = bucketID }
        }
        let needsInlineBucket = context.defaultBucketID == nil
        if needsInlineBucket, !isNewBucketNameShown {
            newBucketName = Bucket.inboxName
            baseline?.newBucketName = Bucket.inboxName
        }
        isNewBucketNameShown = needsInlineBucket
    }

    /// Edit mode: the fields load once from the saved task; later snapshots refresh only the
    /// calendar limit and the bucket names, so typed values are never overwritten.
    private func apply(_ snapshot: TaskEditorSnapshot) {
        calendarLowerBound = snapshot.today
        bucketOptions = snapshot.buckets.map { BucketOption(id: $0.id, name: $0.name) }
        guard baseline == nil else { return }
        let saved = TaskEditorFields(task: snapshot.placedTask.task)
        title = saved.title
        effort = saved.effort
        deadlineKind = saved.deadlineKind
        deadlineDay = saved.deadlineDay
        bucketID = saved.bucketID
        baseline = saved
    }

    private func submit() async throws {
        let draft = currentFields.draft
        switch mode {
        case .new(let origin):
            let inlineName = isNewBucketNameShown ? newBucketName : nil
            _ = try await interactor.createTask(draft, newBucketName: inlineName, origin: origin)
        case .edit(let taskID):
            _ = try await interactor.updateTask(taskID, with: draft)
        }
    }

    /// A missing date also opens the deadline section on the calendar (AC-9).
    private func show(_ error: TaskValidationError) {
        let messages = TaskEditorMessages(error)
        titleMessage = messages.title
        deadlineMessage = messages.deadline
        if messages.deadline != nil {
            isDeadlineSectionExpanded = true
        }
    }
}
