import Foundation

/// Sprint commands shared by several feature protocols (SP TSD 5.1, 5.5): one method satisfies the
/// identical requirement in `BucketDetailInteractor`, `TaskEditorInteractor` and `MySprintInteractor`.
/// Each write is followed by `recordDataChange()`; none shows a toast. Track 2.
extension CoreInteractor {
    /// SP TSD 5.5 "Add one" (AC-14, AC-16, AC-17, AC-34, AC-43, AC-44): `SprintMembershipPolicy.pull`;
    /// `.unchanged` and guard errors write nothing. Also accepts the O-2 offer's slot.
    /// Throws `TaskActionError`, `PersistenceError`.
    func addToSprint(_ taskID: TaskID, slot: SprintSlot) async throws {
        let schedule = try await scheduleForSprintCommand()
        let task = try await storedTask(taskID)
        let placement = SprintPlacementPolicy.placement(of: task, currentSprint: schedule.currentSprint)
        let outcome = try SprintMembershipPolicy.pull(task: task, placement: placement, slot: slot, schedule: schedule).get()
        guard case .updated(let updated) = outcome else { return }
        try await taskManager.update(updated)
        await recordDataChange()
    }

    /// SP TSD 5.5 "Send back" (AC-25, AC-49, AC-64, AC-65): membership nil, count 0; no toast.
    /// Throws `TaskActionError`, `PersistenceError`.
    func sendBackToBucket(_ taskID: TaskID) async throws {
        let schedule = try await scheduleForSprintCommand()
        let task = try await storedTask(taskID)
        let placement = SprintPlacementPolicy.placement(of: task, currentSprint: schedule.currentSprint)
        let updated = try SprintMembershipPolicy.sendBack(task: task, placement: placement).get()
        try await taskManager.update(updated)
        await recordDataChange()
    }

    /// SP TSD 5.5 "Mark not done" (AC-31, AC-48). Throws `TaskActionError`, `PersistenceError`.
    func markNotDone(_ taskID: TaskID) async throws {
        let schedule = try await scheduleForSprintCommand()
        let task = try await storedTask(taskID)
        let placement = SprintPlacementPolicy.placement(of: task, currentSprint: schedule.currentSprint)
        let updated = try SprintMembershipPolicy.markNotDone(task: task, placement: placement).get()
        try await taskManager.update(updated)
        await recordDataChange()
    }

    /// BT TSD 5.3 "Create task" step 5 (origin `.mySprint`, AC-19 to AC-22): returns `task` with
    /// `SprintMembership(sprintStart: current.start, carriedCount: 0)`; nothing is written here.
    /// Throws `TaskActionError.noActiveSprint`, `PersistenceError`.
    func placeInActiveSprint(_ task: Task) async throws -> Task {
        let schedule = try await scheduleForSprintCommand()
        var placed = task
        placed.sprintMembership = SprintMembership(sprintStart: schedule.currentSprint.start, carriedCount: 0)
        return placed
    }

    /// The stored schedule, or `TaskActionError.noActiveSprint` (SP TSD 5.4 `currentSchedule()`).
    /// Iteration 2 stand-in: the day evaluation (`ensureDayEvaluated()`) comes with rollover and will
    /// replace this read.
    func scheduleForSprintCommand() async throws -> SprintSchedule {
        guard let schedule = try await sprintManager.schedule() else { throw TaskActionError.noActiveSprint }
        return schedule
    }

    /// The stored task, or `TaskActionError.taskNotFound`.
    private func storedTask(_ taskID: TaskID) async throws -> Task {
        guard let task = try await taskManager.task(taskID) else { throw TaskActionError.taskNotFound }
        return task
    }
}
