import Foundation
import Observation

/// S-08 Bucket detail. TSD BT 8.2, iteration 1 subset (no row actions, no bucket rename or delete).
@MainActor
@Observable
final class BucketDetailViewModel {
    enum State: Equatable {
        case loading
        /// "Nothing in Work yet" / "Add a task to keep it here." (AC-18).
        case empty(EmptyStateDisplay)
        /// Context `.myBuckets`, ordered (AC-25).
        case tasks([TaskRowDisplay])
        /// The bucket no longer exists; the View pops to S-07.
        case bucketGone
    }

    let bucketID: BucketID
    /// The bucket name.
    private(set) var title: String = ""
    private(set) var state: State = .loading
    /// The task editor sheet, built by the builder closure.
    var presented: TaskEditorLaunch? = nil
    /// Drives O-3 "Add to sprint" (AC-38); the View binds it to `addToSprintDialog`.
    var pullInChoice: TaskID? = nil
    /// A row's done button is disabled until its call returns.
    private(set) var inFlight: Set<TaskID> = []
    /// O-5 action variant "Nothing was changed. Try again."
    private(set) var alert: SaveErrorAlert? = nil

    private let interactor: any BucketDetailInteractor
    /// Formats the dates; tests pass en_GB.
    private let locale: Locale

    init(interactor: any BucketDetailInteractor, bucketID: BucketID, locale: Locale = .autoupdatingCurrent) {
        self.interactor = interactor
        self.bucketID = bucketID
        self.locale = locale
    }

    /// Follows `bucketDetailUpdates(for:)` and maps each snapshot.
    func load() async {
        for await snapshot in interactor.bucketDetailUpdates(for: bucketID) {
            apply(snapshot)
        }
    }

    /// "+" and the empty-state button: new mode, origin `.bucketDetail(bucketID)` (AC-12).
    func newTask() {
        presented = TaskEditorLaunch(mode: .new(.bucketDetail(bucketID)))
    }

    /// Row tap: edit mode.
    func openTask(_ taskID: TaskID) {
        presented = TaskEditorLaunch(mode: .edit(taskID))
    }

    // MARK: - Row intents (TSD BT 8.2; Track 1)

    /// Done button, swipe and context menu (AC-28, AC-35).
    func markDone(_ taskID: TaskID) async {
        fatalError("Iteration 2 stub")
    }

    /// Swipe and context menu; no confirmation, undo toast (AC-15).
    func delete(_ taskID: TaskID) async {
        fatalError("Iteration 2 stub")
    }

    /// "Add to sprint" swipe: presents O-3 for the task.
    func choosePullIn(for taskID: TaskID) {
        fatalError("Iteration 2 stub")
    }

    /// The O-3 choice (also the context-menu submenu items): `BucketDetailInteractor.addToSprint(_:slot:)`.
    func addToSprint(_ taskID: TaskID, slot: SprintSlot) async {
        fatalError("Iteration 2 stub")
    }

    func retryAfterAlert() async {
        fatalError("Iteration 2 stub")
    }

    func dismissAlert() {
        fatalError("Iteration 2 stub")
    }

    /// The "+" toolbar label and the empty-state button.
    var newTaskTitle: String { BucketDetailCopy.newTaskTitle }
    var emptyStateSymbol: String { BucketDetailCopy.emptyStateSymbol }

    // MARK: - Private

    private func apply(_ snapshot: BucketDetailSnapshot?) {
        guard let snapshot else {
            if state != .bucketGone { state = .bucketGone }
            return
        }
        let name = snapshot.bucket.name
        if title != name { title = name }
        let next: State
        if snapshot.tasks.isEmpty {
            next = .empty(BucketDetailCopy.emptyState(bucketName: name))
        } else {
            next = .tasks(snapshot.tasks.map {
                TaskRowDisplayMapper.display(for: $0, today: snapshot.today, context: .myBuckets, locale: locale)
            })
        }
        if state != next { state = next }
    }
}
