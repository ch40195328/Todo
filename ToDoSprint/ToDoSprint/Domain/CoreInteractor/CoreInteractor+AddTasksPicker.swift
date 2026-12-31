import Foundation

/// S-04 Add tasks picker (SP TSD 5.1, 5.5 "Add several"). Track 2.
extension CoreInteractor: AddTasksPickerInteractor {
    /// `PullCandidatePolicy.candidates` over the task, bucket, schedule and day streams.
    func pullCandidateUpdates() -> AsyncStream<PullCandidatesSnapshot> {
        fatalError("Iteration 2 stub")
    }

    /// `currentSchedule` -> `tasks()` -> `pull` each selected ID, quietly skipping IDs no longer eligible
    /// -> one `taskManager.update(changed)` -> `recordDataChange()`. All or none. Throws `PersistenceError`.
    func addToSprint(_ taskIDs: [TaskID], slot: SprintSlot) async throws {
        fatalError("Iteration 2 stub")
    }
}
