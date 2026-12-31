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
        fatalError("Iteration 4 stub")
    }

    /// One `PlanningSnapshot` for a fixed target (PL TSD 5.4 step 5); nil when the window for
    /// `target.mode` no longer has this target (the stream then emits `.ended`).
    nonisolated static func planningSnapshot(
        target: PlanningTarget,
        tasks: [Task],
        buckets: [Bucket],
        schedule: SprintSchedule,
        today: CalendarDay
    ) -> PlanningSnapshot? {
        fatalError("Iteration 4 stub")
    }

    /// The next-sprint suggestions the card counts (PL TSD 3, SC TSD 6.3 step 3), by the rule of PL TSD
    /// 6.2 for the next-sprint window only (the card never counts this-sprint planning, PL AC-27, AC-38).
    /// Only an explicit Skip or an Add removes a suggestion (AC-47).
    nonisolated static func nextSprintSuggestions(
        tasks: [Task],
        buckets: [Bucket],
        schedule: SprintSchedule,
        today: CalendarDay
    ) -> [PlacedTask] {
        fatalError("Iteration 4 stub")
    }

    /// Undo of "Added to …" (PL TSD 5.4, AC-23), from `restore(_:)`. A missing task or nothing to undo:
    /// nothing happens. Does not dismiss the bar, call `recordDataChange()` or `evaluateDay()` (BT 5.4).
    /// Throws `PersistenceError`.
    func undoAcceptedSuggestion(taskID: TaskID, plannedSprintStart: CalendarDay) async throws {
        fatalError("Iteration 4 stub")
    }

    /// Undo of "Skipped …" (PL TSD 5.4, AC-45), from `restore(_:)`. A missing task or an absent key:
    /// nothing happens. Throws `PersistenceError`.
    func undoSkippedSuggestion(taskID: TaskID, plannedSprintStart: CalendarDay) async throws {
        fatalError("Iteration 4 stub")
    }
}
