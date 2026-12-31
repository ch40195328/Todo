import Foundation

/// The More menu entry (SP AC-60). Pure. SP TSD 6.7. Reused by `PlanningWindowPolicy`; never produces a card.
enum PlanningEntryPolicy {
    /// `.planThisSprint` when `!schedule.isFirstSprint` and the position's day number is 1 or 2;
    /// else `.planNextSprint`.
    static func entry(schedule: SprintSchedule, today: CalendarDay) -> PlanningEntry {
        fatalError("Iteration 4 stub")
    }
}
