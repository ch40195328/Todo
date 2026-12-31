import Foundation

/// S-04 Add tasks picker (SP TSD 5.1, 5.5 "Add several"). Track 2.
extension CoreInteractor: AddTasksPickerInteractor {
    /// `PullCandidatePolicy.candidates` over the task, bucket, schedule and day streams. Nothing is
    /// emitted while no schedule exists, or while it is not yet evaluated for today (SP TSD 5.4).
    func pullCandidateUpdates() -> AsyncStream<PullCandidatesSnapshot> {
        let catalog = Self.mergeLatest(bucketManager.bucketUpdates(), taskManager.taskUpdates())
        let calendar = Self.mergeLatest(sprintManager.scheduleUpdates(), dayManager.dayUpdates())
        return Self.mergeLatest(catalog, calendar).compactMapDistinct { catalog, calendar in
            let (buckets, tasks) = catalog
            guard let schedule = CoreInteractor.evaluatedSchedule(calendar.0, today: calendar.1) else { return nil }
            return PullCandidatePolicy.candidates(tasks: tasks, buckets: buckets, schedule: schedule)
        }
    }

    /// `currentSchedule` -> `tasks()` -> `pull` each selected ID, quietly skipping IDs no longer eligible
    /// -> one `taskManager.update(changed)` -> `recordDataChange()`. All or none. Throws `PersistenceError`.
    /// Nothing left to change writes nothing.
    func addToSprint(_ taskIDs: [TaskID], slot: SprintSlot) async throws {
        let schedule = try await currentSchedule()
        let wanted = Set(taskIDs)
        let changed = try await taskManager.tasks().filter { wanted.contains($0.id) }.compactMap { task -> Task? in
            let placement = SprintPlacementPolicy.placement(of: task, currentSprint: schedule.currentSprint)
            guard
                case .success(.updated(let updated)) = SprintMembershipPolicy.pull(
                    task: task, placement: placement, slot: slot, schedule: schedule
                )
            else { return nil }
            return updated
        }
        guard !changed.isEmpty else { return }
        try await taskManager.update(changed)
        await recordDataChange()
    }
}
