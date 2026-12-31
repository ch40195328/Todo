import Foundation

/// The More menu entry (SP AC-60). Pure. SP TSD 6.7. Reused by `PlanningWindowPolicy`; never produces a card.
enum PlanningEntryPolicy {
    /// `.planThisSprint` when `!schedule.isFirstSprint` and the position's day number is 1 or 2;
    /// else `.planNextSprint`. The position is clamped, so a clock set back before the start reads Day 1
    /// and counts as day 1 (decision of 2026-12-28).
    static func entry(schedule: SprintSchedule, today: CalendarDay) -> PlanningEntry {
        guard !schedule.isFirstSprint else { return .planNextSprint }
        let dayNumber = SprintWindowPolicy.position(of: schedule.currentSprint, today: today).dayNumber
        return dayNumber <= 2 ? .planThisSprint : .planNextSprint
    }
}
