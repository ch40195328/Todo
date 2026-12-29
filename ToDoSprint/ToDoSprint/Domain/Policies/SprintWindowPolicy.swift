import Foundation

/// Pure sprint date rules. Only CoreInteractor calls it; time arrives as a parameter. TSD SP 6.1.
enum SprintWindowPolicy {
    /// `lastDay = start + days - 1`, `nextSprintStart = start + days`.
    static func sprint(start: CalendarDay, length: SprintLength) -> Sprint {
        Sprint(
            start: start,
            length: length,
            lastDay: start.adding(days: length.days - 1),
            nextSprintStart: start.adding(days: length.days)
        )
    }

    /// Sprint 1 starts today; `nextLength = length`; `previousSprintStart = nil`; `evaluatedThrough = today`.
    static func firstSchedule(today: CalendarDay, length: SprintLength) -> SprintSchedule {
        SprintSchedule(
            firstSprintStart: today,
            currentSprint: sprint(start: today, length: length),
            nextLength: length,
            previousSprintStart: nil,
            evaluatedThrough: today
        )
    }

    /// For each allowed length, the last day of a sprint that starts today (onboarding rows).
    static func lengthOptions(today: CalendarDay) -> [SprintLengthOption] {
        SprintLength.allowedWeeks.compactMap { weeks in
            guard let length = SprintLength(weeks: weeks) else { return nil }
            return SprintLengthOption(length: length, lastDay: sprint(start: today, length: length).lastDay)
        }
    }

    /// `dayNumber = clamp(start.days(to: today) + 1, 1, length.days)`. Before the start it reads Day 1.
    static func position(of sprint: Sprint, today: CalendarDay) -> SprintPosition {
        let lengthInDays = sprint.length.days
        let raw = sprint.start.days(to: today) + 1
        return SprintPosition(
            dayNumber: min(max(raw, 1), lengthInDays),
            lengthInDays: lengthInDays,
            lastDay: sprint.lastDay
        )
    }
}
