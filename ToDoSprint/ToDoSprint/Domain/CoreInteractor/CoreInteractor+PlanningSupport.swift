import Foundation

/// Shared planning helpers (PL TSD 5.2 `+PlanningSupport`). The pure ones are `nonisolated static`, so
/// stream transforms (My Sprint, the card recorder, the planning stream) can call them. Track B.
extension CoreInteractor {
    /// `PlanningWindowPolicy.window(for:schedule:today:)`.
    nonisolated static func planningWindow(
        for mode: PlanningEntry,
        schedule: SprintSchedule,
        today: CalendarDay
    ) -> PlanningWindow? {
        PlanningWindowPolicy.window(for: mode, schedule: schedule, today: today)
    }

    /// One `PlanningSnapshot` for a fixed target (PL TSD 5.4 step 5); nil when the window for
    /// `target.mode` no longer has this target (the stream then emits `.ended`).
    /// Tasks whose bucket is missing are left out (BT TSD 3).
    nonisolated static func planningSnapshot(
        target: PlanningTarget,
        tasks: [Task],
        buckets: [Bucket],
        schedule: SprintSchedule,
        today: CalendarDay
    ) -> PlanningSnapshot? {
        guard let window = planningWindow(for: target.mode, schedule: schedule, today: today),
              window.target == target else { return nil }
        let names = Dictionary(buckets.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        let placed = tasks.compactMap { task -> PlacedTask? in
            guard let bucketName = names[task.bucketID] else { return nil }
            let placement = SprintPlacementPolicy.placement(of: task, currentSprint: schedule.currentSprint)
            return PlacedTask(task: task, placement: placement, bucketName: bucketName)
        }
        return PlanningSnapshot(
            today: today,
            window: window,
            suggestions: PlanningSuggestionPolicy.suggestions(tasks: tasks, buckets: buckets, window: window),
            total: PlanningTotalPolicy.total(placed: placed, mode: target.mode),
            hasHandledSuggestions: PlanningSuggestionPolicy.hasHandledSuggestions(
                tasks: placed.map(\.task),
                window: window
            ),
            hasAnyTask: PlanningSuggestionPolicy.hasAnyTask(placed: placed)
        )
    }

    /// The next-sprint suggestions the card counts (PL TSD 3, SC TSD 6.3 step 3), by the rule of PL TSD
    /// 6.2 for the next-sprint window only (the card never counts this-sprint planning, PL AC-27, AC-38).
    /// Only an explicit Skip or an Add removes a suggestion (AC-47). Empty on days 1 and 2 of a sprint
    /// after the first, where next-sprint planning is not offered.
    nonisolated static func nextSprintSuggestions(
        tasks: [Task],
        buckets: [Bucket],
        schedule: SprintSchedule,
        today: CalendarDay
    ) -> [PlacedTask] {
        guard let window = planningWindow(for: .planNextSprint, schedule: schedule, today: today) else { return [] }
        return PlanningSuggestionPolicy.suggestions(tasks: tasks, buckets: buckets, window: window)
    }

    /// Undo of "Added to …" (PL TSD 5.4, AC-23), from `restore(_:)`. Targets the planned sprint, not the
    /// screen. A missing task or nothing to undo writes nothing and throws `TaskActionError.taskNotFound`,
    /// which `undo(_:)` turns into `UndoError.noLongerAvailable` (the bar ends, nothing is announced).
    /// Does not dismiss the bar, call `recordDataChange()` or `evaluateDay()` (BT 5.4).
    /// Throws `PersistenceError`.
    func undoAcceptedSuggestion(taskID: TaskID, plannedSprintStart: CalendarDay) async throws {
        guard let task = try await taskManager.task(taskID),
              let updated = PlanningDecisionPolicy.undoAccept(task, plannedSprintStart: plannedSprintStart)
        else { throw TaskActionError.taskNotFound }
        try await taskManager.update(updated)
    }

    /// Undo of "Skipped …" (PL TSD 5.4, AC-45), from `restore(_:)`. A missing task or an absent key
    /// writes nothing and throws `TaskActionError.taskNotFound` (as above). Throws `PersistenceError`.
    func undoSkippedSuggestion(taskID: TaskID, plannedSprintStart: CalendarDay) async throws {
        guard let task = try await taskManager.task(taskID),
              let updated = PlanningDecisionPolicy.undoSkip(task, plannedSprintStart: plannedSprintStart)
        else { throw TaskActionError.taskNotFound }
        try await taskManager.update(updated)
    }
}
