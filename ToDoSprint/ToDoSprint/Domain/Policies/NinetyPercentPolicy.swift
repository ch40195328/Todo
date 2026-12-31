import Foundation

/// The check day and the check period (SC 3.1; AC-25, AC-38). Pure. SC TSD 7.1.
enum NinetyPercentPolicy {
    /// `min((9 * days + 9) / 10, days - 1)`, `days = length.days`: 7 -> 6, 14 -> 13, 21 -> 19, 28 -> 26.
    /// Always below `days` (AC-38).
    static func checkDayNumber(for length: SprintLength) -> Int {
        fatalError("Iteration 4 stub")
    }

    /// `sprint.start + checkDayNumber(for: sprint.length) - 1`; uses `sprint.length`, never the pending
    /// next length (AC-25).
    static func checkDay(of sprint: Sprint) -> CalendarDay {
        fatalError("Iteration 4 stub")
    }

    /// `checkDay(of: sprint) <= today && today <= sprint.lastDay`.
    static func isInCheckPeriod(_ sprint: Sprint, today: CalendarDay) -> Bool {
        fatalError("Iteration 4 stub")
    }
}
