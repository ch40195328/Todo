import Foundation

/// Task commands shared by several feature protocols (BT TSD 5.1): one method satisfies the identical
/// requirement in `BucketDetailInteractor`, `TaskEditorInteractor` and `MySprintInteractor`. Each starts
/// with `ensureDayEvaluated()` (SP TSD 5.4), so it acts on the tasks as they are today.
extension CoreInteractor {
    /// BT TSD 5.3 "Mark done" (AC-28, AC-35, AC-36, AC-42; SP AC-24): `TaskCompletionPolicy`; in no sprint
    /// shows the "Marked done" undo toast; in the active sprint moves to Done with no toast. A task that is
    /// already done is left as it is (no write, no data change).
    /// Throws `TaskActionError`, `PersistenceError`.
    func markDone(_ taskID: TaskID) async throws {
        try await ensureDayEvaluated()
        let task = try await storedTask(taskID)
        let schedule = try await sprintManager.schedule()
        let placement = SprintPlacementPolicy.placement(of: task, currentSprint: schedule?.currentSprint)
        let completion = try TaskCompletionPolicy.complete(task, placement: placement, today: dayManager.today()).get()
        guard completion.updated != task else { return }
        try await taskManager.update(completion.updated)
        await recordDataChange()
        if completion.offersUndo {
            await showUndo(.completedOutsideSprint(before: task))
        }
    }

    /// BT TSD 5.3 "Delete task" (AC-15, AC-27; SP AC-35): snapshot, delete, `recordDataChange()`,
    /// `showUndo(.deletedTask(snapshot))`. No confirmation. Removing it from any sprint is implicit:
    /// the membership is a field of the deleted task. Throws `TaskActionError`, `PersistenceError`.
    func deleteTask(_ taskID: TaskID) async throws {
        try await ensureDayEvaluated()
        let snapshot = try await storedTask(taskID)
        try await taskManager.delete([taskID])
        await recordDataChange()
        await showUndo(.deletedTask(snapshot))
    }

    /// The stored task, or `TaskActionError.taskNotFound` (deleted elsewhere; the row leaves via the stream).
    private func storedTask(_ taskID: TaskID) async throws -> Task {
        guard let task = try await taskManager.task(taskID) else {
            throw TaskActionError.taskNotFound
        }
        return task
    }
}
