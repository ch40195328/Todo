import Foundation

/// S-04 Add tasks picker. TSD SP 7.
@MainActor
protocol AddTasksPickerInteractor {
    /// The current candidates, then on every relevant change; equal consecutive values dropped.
    func pullCandidateUpdates() -> AsyncStream<PullCandidatesSnapshot>
    /// One save, all or none; IDs no longer eligible are skipped quietly (AC-12). Throws `PersistenceError`.
    func addToSprint(_ taskIDs: [TaskID], slot: SprintSlot) async throws
}
