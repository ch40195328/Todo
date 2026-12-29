import Foundation
import Testing
@testable import ToDoSprint

/// Developer checks of pure date logic (not the test-engineer's AC suite).
struct CalendarDayDevTests {
    @Test(arguments: [
        (CalendarDay(year: 2024, month: 12, day: 30), 13, CalendarDay(year: 2025, month: 1, day: 12)),
        (CalendarDay(year: 2024, month: 2, day: 28), 1, CalendarDay(year: 2024, month: 2, day: 29)),
        (CalendarDay(year: 2023, month: 2, day: 28), 1, CalendarDay(year: 2023, month: 3, day: 1)),
        (CalendarDay(year: 2000, month: 3, day: 1), -1, CalendarDay(year: 2000, month: 2, day: 29)),
        (CalendarDay(year: 1970, month: 1, day: 1), -1, CalendarDay(year: 1969, month: 12, day: 31)),
    ])
    func addingDays(start: CalendarDay, offset: Int, expected: CalendarDay) {
        #expect(start.adding(days: offset) == expected)
        #expect(start.days(to: expected) == offset)
        #expect(expected.days(to: start) == -offset)
    }

    @Test func ordering() {
        #expect(CalendarDay(year: 2024, month: 12, day: 31) < CalendarDay(year: 2025, month: 1, day: 1))
        #expect(!(CalendarDay(year: 2025, month: 1, day: 1) < CalendarDay(year: 2025, month: 1, day: 1)))
    }

    @Test func dateInitUsesCalendarTimeZone() throws {
        let instant = Date(timeIntervalSince1970: 1_736_640_000) // 2025-01-12 00:00 UTC
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/New_York"))
        #expect(CalendarDay(date: instant, calendar: calendar) == CalendarDay(year: 2025, month: 1, day: 11))
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        #expect(CalendarDay(date: instant, calendar: calendar) == CalendarDay(year: 2025, month: 1, day: 12))
    }

    @Test func formatter() {
        let day = CalendarDay(year: 2025, month: 1, day: 12)
        let britain = Locale(identifier: "en_GB")
        #expect(DayFormatter.short(day, locale: britain) == "Sun 12 Jan")
        #expect(DayFormatter.long(day, locale: britain) == "Sunday 12 January")
        #expect(DayFormatter.short(CalendarDay(year: 2026, month: 12, day: 29), locale: britain) == "Tue 29 Dec")
        #expect(DayFormatter.short(day, locale: Locale(identifier: "en_US")) == "Sun, Jan 12")
    }

    @Test func dayKeyRoundTrip() {
        let day = CalendarDay(year: 2026, month: 12, day: 29)
        #expect(DayKey.key(for: day) == 20_261_229)
        #expect(DayKey.day(from: 20_261_229) == day)
        #expect(DayKey.day(from: 20_250_231) == nil)
        #expect(DayKey.day(from: nil) == nil)
    }

    @Test func positionClampsAndLengthOptions() throws {
        let start = CalendarDay(year: 2024, month: 12, day: 30)
        let sprint = SprintWindowPolicy.sprint(start: start, length: .default)
        #expect(sprint.lastDay == CalendarDay(year: 2025, month: 1, day: 12))
        #expect(SprintWindowPolicy.position(of: sprint, today: start.adding(days: -3)).dayNumber == 1)
        #expect(SprintWindowPolicy.position(of: sprint, today: start.adding(days: 4)).dayNumber == 5)
        #expect(SprintWindowPolicy.position(of: sprint, today: start.adding(days: 40)).dayNumber == 14)
        let options = SprintWindowPolicy.lengthOptions(today: start)
        #expect(options.map(\.length.weeks) == [1, 2, 3, 4])
        #expect(options.last?.lastDay == CalendarDay(year: 2025, month: 1, day: 26))
        #expect(SprintLength(weeks: 0) == nil && SprintLength(weeks: 5) == nil)
    }
}
