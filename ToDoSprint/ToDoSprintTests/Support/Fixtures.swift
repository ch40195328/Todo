import Foundation
@testable import ToDoSprint

/// Shared test data. Dates follow the APP-FLOW example calendar, placed in 2029/2030 so the
/// weekdays are real: sprint 1 runs Sun 30 Dec 2029 to Sat 12 Jan 2030 (14 days).
/// Every Sprint here is written out by hand, never built through the code under test.
enum Fixtures {
    static func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
        CalendarDay(year: year, month: month, day: day)
    }

    /// Every date expectation ("Sat 12 Jan", "Saturday 12 January") is written for this locale
    /// (SP TSD: formatting tests pin en_GB), so the machine locale never changes a result.
    static let gbLocale = Locale(identifier: "en_GB")

    /// A length the tests know to be valid. Crashes on the iteration 0 stub, by design.
    static func weeks(_ weeks: Int) -> SprintLength {
        guard let length = SprintLength(weeks: weeks) else {
            preconditionFailure("SprintLength(weeks: \(weeks)) returned nil in a fixture")
        }
        return length
    }

    /// Sun 30 Dec 2029.
    static let sprintOneStart = day(2029, 12, 30)
    /// Sat 12 Jan 2030, last day of a 2-week sprint 1.
    static let sprintOneLastDay = day(2030, 1, 12)
    /// Sun 13 Jan 2030.
    static let sprintTwoStart = day(2030, 1, 13)

    /// Sprint 1, 2 weeks: Sun 30 Dec 2029 to Sat 12 Jan 2030.
    static func twoWeekSprintOne() -> Sprint {
        Sprint(start: sprintOneStart, length: weeks(2), lastDay: sprintOneLastDay, nextSprintStart: sprintTwoStart)
    }

    /// The schedule `SprintWindowPolicy.firstSchedule(today: 30 Dec 2029, length: 2 weeks)` must produce.
    static func firstScheduleTwoWeeks() -> SprintSchedule {
        SprintSchedule(
            firstSprintStart: sprintOneStart,
            currentSprint: twoWeekSprintOne(),
            nextLength: weeks(2),
            previousSprintStart: nil,
            evaluatedThrough: sprintOneStart
        )
    }

    /// Sprint 1 (2 weeks), evaluated through `day`, so snapshot gating (SP TSD 5.4) never hides it.
    static func scheduleSprintOne(evaluatedThrough day: CalendarDay) -> SprintSchedule {
        SprintSchedule(
            firstSprintStart: sprintOneStart,
            currentSprint: twoWeekSprintOne(),
            nextLength: weeks(2),
            previousSprintStart: nil,
            evaluatedThrough: day
        )
    }

    /// The four onboarding options for today = Sun 30 Dec 2029.
    static func optionsForSprintOneStart() -> [SprintLengthOption] {
        [
            SprintLengthOption(length: weeks(1), lastDay: day(2030, 1, 5)),
            SprintLengthOption(length: weeks(2), lastDay: day(2030, 1, 12)),
            SprintLengthOption(length: weeks(3), lastDay: day(2030, 1, 19)),
            SprintLengthOption(length: weeks(4), lastDay: day(2030, 1, 26)),
        ]
    }

    /// A UTC instant, for building `Date`s without the real clock.
    static func utc(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone("UTC")
        let components = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        guard let date = calendar.date(from: components) else {
            preconditionFailure("invalid UTC date in a fixture")
        }
        return date
    }

    /// A time zone the tests know to exist. Fails with a message instead of a force unwrap.
    static func timeZone(_ identifier: String) -> TimeZone {
        guard let zone = TimeZone(identifier: identifier) else {
            preconditionFailure("unknown time zone \(identifier) in a fixture")
        }
        return zone
    }

    static func gregorian(timeZone identifier: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone(identifier)
        return calendar
    }
}
