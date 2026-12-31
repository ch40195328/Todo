import Foundation

/// S-03a Sprint check (SC TSD 6.5, 6.7). Track A.
extension CoreInteractor: SprintCheckInteractor {
    /// Merges tasks, buckets, schedule and day with snapshot gating; `.ended` and finish once
    /// `currentSprint.start != sprintStart` or the check period no longer applies (a sprint end, or the
    /// clock set back before the check day); otherwise the undecided tasks ordered by
    /// `TaskOrderingPolicy.deadlineOrderFirmFirst`. Equal consecutive values dropped. Rebuilt on every
    /// task change, so edits, deletions, undos, expiry and arrivals show at once (AC-16 to AC-18, AC-33).
    func sprintCheckUpdates(for sprintStart: CalendarDay) -> AsyncStream<SprintCheckUpdate> {
        wrapUpInputs(includesCardMemory: false)
            .compactMapDistinct { inputs in CoreInteractor.sprintCheckUpdate(inputs, sprintStart: sprintStart) }
            .finishing { $0 == .ended }
    }

    /// SC TSD 6.5: `currentSchedule()` (the day is evaluated first), the period and sprint guard
    /// (`.checkNotAvailable`), the undecided guard (`.noLongerUndecided`), one `taskManager.update`, then
    /// `recordDataChange()`. No toast for any choice (AC-36). Title, effort, deadline and bucket never
    /// change; no other task is written (AC-10, AC-19).
    func applyChoice(_ choice: SprintCheckChoice, to taskID: TaskID, for sprintStart: CalendarDay) async throws {
        let schedule = try await currentSchedule()
        let today = dayManager.today()
        guard schedule.currentSprint.start == sprintStart,
              NinetyPercentPolicy.isInCheckPeriod(schedule.currentSprint, today: today) else {
            throw SprintCheckError.checkNotAvailable
        }
        guard let task = try await taskManager.task(taskID) else { throw TaskActionError.taskNotFound }
        let placement = SprintPlacementPolicy.placement(of: task, currentSprint: schedule.currentSprint)
        guard SprintCheckPolicy.isUndecided(task, placement: placement) else {
            throw SprintCheckError.noLongerUndecided
        }
        let updated: Task
        switch choice {
        case .done:
            // The shared mark-done rule (BT 6.8): `.done(today)`, membership kept, no toast.
            updated = try TaskCompletionPolicy.complete(task, placement: placement, today: today).get().updated
        case .carryToNextSprint:
            updated = try SprintCarryPolicy.carry(task, placement: placement, schedule: schedule).get()
        case .sendBackToBucket:
            updated = try SprintMembershipPolicy.sendBack(task: task, placement: placement).get()
        }
        try await taskManager.update(updated)
        await recordDataChange()
    }

    /// One check value for a gated combination (SC TSD 6.7 steps 2 and 3).
    nonisolated static func sprintCheckUpdate(_ inputs: WrapUpStreamInputs, sprintStart: CalendarDay) -> SprintCheckUpdate {
        let sprint = inputs.schedule.currentSprint
        guard sprint.start == sprintStart, NinetyPercentPolicy.isInCheckPeriod(sprint, today: inputs.today) else {
            return .ended
        }
        let undecided = SprintCheckPolicy.undecided(placedTasks(inputs.tasks, buckets: inputs.buckets, currentSprint: sprint))
        let byID = Dictionary(undecided.map { ($0.task.id, $0) }, uniquingKeysWith: { first, _ in first })
        let ordered = TaskOrderingPolicy.deadlineOrderFirmFirst(undecided.map(\.task)).compactMap { byID[$0.id] }
        return .snapshot(SprintCheckSnapshot(today: inputs.today, sprintStart: sprintStart, items: ordered))
    }
}
