import Foundation

/// One sprint. `lastDay` is inclusive; `nextSprintStart` is `lastDay + 1`. TSD BT 2.
struct Sprint: Hashable, Sendable {
    let start: CalendarDay
    /// The length in force when this sprint began.
    let length: SprintLength
    let lastDay: CalendarDay
    let nextSprintStart: CalendarDay
}

/// The one persisted sprint state. No history. TSD SP 2.
struct SprintSchedule: Hashable, Sendable {
    /// Identifies sprint 1.
    let firstSprintStart: CalendarDay
    /// Exactly one active sprint.
    let currentSprint: Sprint
    /// Latest choice, used by every later sprint.
    let nextLength: SprintLength
    /// Current start before the latest rollover; nil in sprint 1.
    let previousSprintStart: CalendarDay?
    /// Latest day the day evaluation was applied for.
    let evaluatedThrough: CalendarDay

    var isFirstSprint: Bool { currentSprint.start == firstSprintStart }
}

/// "Day 5 of 14, last day Sat 12 Jan".
struct SprintPosition: Hashable, Sendable {
    /// 1...lengthInDays, clamped.
    let dayNumber: Int
    let lengthInDays: Int
    let lastDay: CalendarDay
}

extension Sprint {
    /// `lastDay = start + length.days - 1`, `nextSprintStart = start + length.days`.
    /// The one place this arithmetic lives; the Policy and the Manager's mapper both call it.
    init(start: CalendarDay, length: SprintLength) {
        self.init(
            start: start,
            length: length,
            lastDay: start.adding(days: length.days - 1),
            nextSprintStart: start.adding(days: length.days)
        )
    }
}
