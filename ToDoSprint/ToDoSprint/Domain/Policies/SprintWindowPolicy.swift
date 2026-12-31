import Foundation

/// Pure sprint date rules. Only CoreInteractor calls it; time arrives as a parameter. TSD SP 6.1.
enum SprintWindowPolicy {
    /// `lastDay = start + days - 1`, `nextSprintStart = start + days` (derived by `Sprint.init(start:length:)`).
    static func sprint(start: CalendarDay, length: SprintLength) -> Sprint {
        Sprint(start: start, length: length)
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

    /// `sprint(start: schedule.currentSprint.nextSprintStart, length: schedule.nextLength)` (SP TSD 6.1).
    static func nextSprint(of schedule: SprintSchedule) -> Sprint {
        sprint(start: schedule.currentSprint.nextSprintStart, length: schedule.nextLength)
    }

    /// SP TSD 6.1 (AC-10, AC-11, AC-41, AC-42, AC-67). `today <= current.lastDay`: the same sprint with
    /// `evaluatedThrough = max(evaluatedThrough, today)`; a clock set back never moves a sprint back.
    /// `today > current.lastDay`: the sprint containing today, counted from `nextSprint(of:)` in steps of
    /// `nextLength.days` (arithmetic, no loop); `previousSprintStart = old current.start`.
    static func advance(_ schedule: SprintSchedule, today: CalendarDay) -> SprintSchedule {
        let current = schedule.currentSprint
        guard today > current.lastDay else {
            return SprintSchedule(
                firstSprintStart: schedule.firstSprintStart,
                currentSprint: current,
                nextLength: schedule.nextLength,
                previousSprintStart: schedule.previousSprintStart,
                evaluatedThrough: max(schedule.evaluatedThrough, today)
            )
        }
        let first = nextSprint(of: schedule)
        let step = schedule.nextLength.days
        let index = first.start.days(to: today) / step
        return SprintSchedule(
            firstSprintStart: schedule.firstSprintStart,
            currentSprint: sprint(start: first.start.adding(days: index * step), length: schedule.nextLength),
            nextLength: schedule.nextLength,
            previousSprintStart: current.start,
            evaluatedThrough: max(schedule.evaluatedThrough, today)
        )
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
