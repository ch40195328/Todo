import Foundation

/// Maps `SprintScheduleRecord` <-> `SprintSchedule` for `SwiftDataSprintManager` (TSD SP 3).
/// `lastDay` and `nextSprintStart` are derived from start and length, never stored.
enum SprintScheduleRecordMapper {
    /// Nil when the first or current start key is missing or invalid (onboarding not finished).
    /// `fellBack` reports a stored length outside `SprintLength.allowedWeeks`, replaced by the default.
    static func schedule(from record: SprintScheduleRecord) -> (schedule: SprintSchedule, fellBack: Bool)? {
        guard
            let firstStart = DayKey.day(from: record.firstSprintStartDayKey),
            let currentStart = DayKey.day(from: record.currentSprintStartDayKey)
        else { return nil }
        let currentLength = SprintLength(weeks: record.currentLengthWeeks)
        let nextLength = SprintLength(weeks: record.nextLengthWeeks)
        let schedule = SprintSchedule(
            firstSprintStart: firstStart,
            currentSprint: sprint(start: currentStart, length: currentLength ?? .default),
            nextLength: nextLength ?? .default,
            previousSprintStart: DayKey.day(from: record.previousSprintStartDayKey),
            evaluatedThrough: DayKey.day(from: record.evaluatedThroughDayKey) ?? currentStart
        )
        return (schedule, currentLength == nil || nextLength == nil)
    }

    static func write(_ schedule: SprintSchedule, to record: SprintScheduleRecord) {
        record.firstSprintStartDayKey = DayKey.key(for: schedule.firstSprintStart)
        record.currentSprintStartDayKey = DayKey.key(for: schedule.currentSprint.start)
        record.currentLengthWeeks = schedule.currentSprint.length.weeks
        record.nextLengthWeeks = schedule.nextLength.weeks
        record.previousSprintStartDayKey = schedule.previousSprintStart.map(DayKey.key(for:))
        record.evaluatedThroughDayKey = DayKey.key(for: schedule.evaluatedThrough)
    }

    /// The same arithmetic as `SprintWindowPolicy.sprint(start:length:)`; Managers do not call Policies (PATTERNS 5).
    private static func sprint(start: CalendarDay, length: SprintLength) -> Sprint {
        Sprint(
            start: start,
            length: length,
            lastDay: start.adding(days: length.days - 1),
            nextSprintStart: start.adding(days: length.days)
        )
    }
}
