import Foundation
import Observation

/// S-08 Bucket detail. TSD BT 8.2, iteration 2 subset (row actions; no bucket rename or delete, the
/// More menu is not in this iteration).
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
    /// "Call bank, marked done" / "Call bank, deleted" (BT UX 4: rows that leave are announced).
    private(set) var announcement: BarAnnouncement? = nil

    /// The call O-5 "Try Again" repeats.
    @ObservationIgnored private var retry: (@MainActor () async -> Void)?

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

    /// Done button, swipe and context menu (AC-28, AC-35): the row leaves; in no sprint the interactor
    /// shows the "Marked done" toast, in This sprint there is none.
    func markDone(_ taskID: TaskID) async {
        let title = rowTitle(taskID)
        await perform(taskID, leaving: title.map { "\($0), marked done" }) { [weak self] in
            await self?.markDone(taskID)
        } call: {
            try await $0.markDone(taskID)
        }
    }

    /// Swipe and context menu; no confirmation, undo toast (AC-15).
    func delete(_ taskID: TaskID) async {
        let title = rowTitle(taskID)
        await perform(taskID, leaving: title.map { "\($0), deleted" }) { [weak self] in
            await self?.delete(taskID)
        } call: {
            try await $0.deleteTask(taskID)
        }
    }

    /// "Add to sprint" swipe: presents O-3 for the task.
    func choosePullIn(for taskID: TaskID) {
        pullInChoice = taskID
    }

    /// The O-3 choice (also the context-menu submenu items): `BucketDetailInteractor.addToSprint(_:slot:)`.
    /// No toast; the row shows its badge (AC-37).
    func addToSprint(_ taskID: TaskID, slot: SprintSlot) async {
        if pullInChoice == taskID { pullInChoice = nil }
        await perform(taskID, leaving: nil) { [weak self] in
            await self?.addToSprint(taskID, slot: slot)
        } call: {
            try await $0.addToSprint(taskID, slot: slot)
        }
    }

    /// O-5 "Try Again": repeats the failed call.
    func retryAfterAlert() async {
        let action = retry
        alert = nil
        retry = nil
        await action?()
    }

    /// O-5 "OK": the row stays as it was.
    func dismissAlert() {
        alert = nil
        retry = nil
    }

    /// The "+" toolbar label and the empty-state button.
    var newTaskTitle: String { BucketDetailCopy.newTaskTitle }
    var emptyStateSymbol: String { BucketDetailCopy.emptyStateSymbol }

    // MARK: - Private

    /// One row command at a time per row. A task gone or no longer eligible is silent (BT TSD 9.2);
    /// a write failure shows O-5 "Nothing was changed. Try again." with a retry.
    private func perform(
        _ taskID: TaskID,
        leaving announcementText: String?,
        retrying action: @escaping @MainActor () async -> Void,
        call: (any BucketDetailInteractor) async throws -> Void
    ) async {
        guard !inFlight.contains(taskID) else { return }
        inFlight.insert(taskID)
        defer { inFlight.remove(taskID) }
        do {
            try await call(interactor)
            if let announcementText { announcement = BarAnnouncement(announcementText) }
        } catch is TaskActionError {
            return
        } catch {
            retry = action
            alert = SaveErrorAlert(title: BucketDetailCopy.saveErrorTitle, message: BucketDetailCopy.saveErrorMessage)
        }
    }

    private func rowTitle(_ taskID: TaskID) -> String? {
        guard case .tasks(let rows) = state else { return nil }
        return rows.first { $0.id == taskID }?.title
    }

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
