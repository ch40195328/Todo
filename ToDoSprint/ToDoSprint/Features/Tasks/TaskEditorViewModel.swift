import Foundation
import Observation

/// S-05 Task editor, new and edit, from My Buckets. TSD BT 8.4, iteration 1 subset (no edit-mode
/// actions, no expired variant, no offer). Computed display text is in `TaskEditorViewModel+Display`.
@MainActor
@Observable
final class TaskEditorViewModel {
    let mode: TaskEditorMode

    // MARK: Draft fields (never cleared on a thrown error, AC-20)

    var title: String = ""
    private(set) var effort: Effort = .default
    private(set) var deadlineKind: DeadlineKind = .someday
    /// No day preselected in new mode (D-15 A).
    private(set) var deadlineDay: CalendarDay? = nil
    private(set) var bucketID: BucketID? = nil
    /// Shown only when no bucket exists, prefilled `Bucket.inboxName` (AC-30).
    var newBucketName: String = ""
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

    private let interactor: any TaskEditorInteractor
    /// Formats the dates; tests pass en_GB.
    let locale: Locale

    init(interactor: any TaskEditorInteractor, mode: TaskEditorMode, locale: Locale = .autoupdatingCurrent) {
        self.interactor = interactor
        self.mode = mode
        self.locale = locale
    }

    /// Follows `newTaskContextUpdates(origin:)` (new) or `taskEditorUpdates(for:)` (edit).
    /// A nil edit snapshot (task gone) closes the sheet.
    func load() async {
        fatalError("Iteration 1 stub")
    }

    func selectEffort(_ effort: Effort) {
        fatalError("Iteration 1 stub")
    }

    /// `.someday` clears `deadlineDay` (AC-10, AC-11).
    func selectDeadlineKind(_ kind: DeadlineKind) {
        fatalError("Iteration 1 stub")
    }

    func selectDeadlineDay(_ day: CalendarDay) {
        fatalError("Iteration 1 stub")
    }

    func selectBucket(_ bucketID: BucketID) {
        fatalError("Iteration 1 stub")
    }

    /// The Deadline chip toggles the inline section.
    func toggleDeadlineSection() {
        fatalError("Iteration 1 stub")
    }

    /// "Save" or the return key: create (new) or update (edit); closes on success.
    func save() async {
        fatalError("Iteration 1 stub")
    }

    /// O-5 "Try Again": repeats the save with the same draft.
    func retryAfterAlert() async {
        fatalError("Iteration 1 stub")
    }

    /// O-5 "OK": every field keeps its value (AC-20).
    func dismissAlert() {
        fatalError("Iteration 1 stub")
    }

    /// "Cancel" or swipe down: closes at once without changes, otherwise shows O-7.
    func cancel() {
        fatalError("Iteration 1 stub")
    }

    /// O-7 "Discard" / "Discard Changes".
    func confirmDiscard() {
        fatalError("Iteration 1 stub")
    }

    /// O-7 "Keep Editing".
    func keepEditing() {
        fatalError("Iteration 1 stub")
    }
}
