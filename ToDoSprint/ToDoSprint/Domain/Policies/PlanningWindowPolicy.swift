import Foundation

/// The planning window and its mode (PL 3.1, 3.2; AC-27, AC-36, AC-38). Pure. PL TSD 6.1.
enum PlanningWindowPolicy {
    /// Nil unless `PlanningEntryPolicy.entry(schedule:today:) == mode` ("Plan this sprint" is nil in
    /// sprint 1 and from day 3; "Plan next sprint" is nil on days 1 and 2 of a sprint after the first).
    /// `.planNextSprint`: `SprintWindowPolicy.nextSprint(of:)`, `firstDay = start`, slot `.nextSprint`.
    /// `.planThisSprint`: the current sprint, `firstDay = today`, slot `.thisSprint`.
    /// `lastDay = plannedSprint.lastDay`; `target = PlanningTarget(mode:, plannedSprintStart:)`.
    static func window(for mode: PlanningEntry, schedule: SprintSchedule, today: CalendarDay) -> PlanningWindow? {
        fatalError("Iteration 4 stub")
    }
}
