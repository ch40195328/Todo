import Foundation

/// Pure sprint date rules. Only CoreInteractor calls it; time arrives as a parameter. TSD SP 6.1.
enum SprintWindowPolicy {
    /// `lastDay = start + days - 1`, `nextSprintStart = start + days`.
    static func sprint(start: CalendarDay, length: SprintLength) -> Sprint {
        fatalError("Iteration 0 stub")
    }

    /// Sprint 1 starts today; `nextLength = length`; `previousSprintStart = nil`; `evaluatedThrough = today`.
    static func firstSchedule(today: CalendarDay, length: SprintLength) -> SprintSchedule {
        fatalError("Iteration 0 stub")
    }

    /// For each allowed length, the last day of a sprint that starts today (onboarding rows).
    static func lengthOptions(today: CalendarDay) -> [SprintLengthOption] {
        fatalError("Iteration 0 stub")
    }

    /// `dayNumber = clamp(start.days(to: today) + 1, 1, length.days)`. Before the start it reads Day 1.
    static func position(of sprint: Sprint, today: CalendarDay) -> SprintPosition {
        fatalError("Iteration 0 stub")
    }
}
