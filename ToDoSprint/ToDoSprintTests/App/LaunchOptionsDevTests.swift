import Foundation
import Testing
@testable import ToDoSprint

/// Developer checks of `-ui-testing-today` parsing and the fixed clock (not the AC suite).
struct LaunchOptionsDevTests {
    private let tokyo = TimeZone(identifier: "Asia/Tokyo")!

    @Test func parsesTodayOnlyTogetherWithUITesting() {
        let options = LaunchOptions(arguments: ["app", "-ui-testing", "-ui-testing-today", "2025-03-14"])
        #expect(options.inMemory)
        #expect(options.fixedToday == DateComponents(year: 2025, month: 3, day: 14))

        let withoutFlag = LaunchOptions(arguments: ["app", "-ui-testing-today", "2025-03-14"])
        #expect(!withoutFlag.inMemory)
        #expect(withoutFlag.fixedToday == nil)
        #expect(withoutFlag.makeClock() is SystemClockService)

        #expect(LaunchOptions(arguments: ["app", "-ui-testing"]).fixedToday == nil)
        #expect(LaunchOptions(arguments: ["app", "-ui-testing", "-ui-testing-today"]).fixedToday == nil)
    }

    @Test(arguments: ["2025-3-14", "25-03-14", "2025/03/14", "2025-03-14x", "", "abcd-ef-gh", "２０２５-03-14"])
    func rejectsMalformedDays(_ text: String) {
        #expect(LaunchOptions.parseDay(text) == nil)
    }

    @Test func impossibleDayFallsBackToTheSystemClock() {
        let options = LaunchOptions(arguments: ["-ui-testing", "-ui-testing-today", "2025-02-30"])
        #expect(options.fixedToday != nil)
        #expect(options.makeClock(timeZone: tokyo) is SystemClockService)
        #expect(FixedClockService(year: 2025, month: 2, day: 30, timeZone: tokyo) == nil)
    }

    @Test func fixedClockIsNoonOfThatDayInTheTimeZone() throws {
        let options = LaunchOptions(arguments: ["-ui-testing", "-ui-testing-today", "2024-02-29"])
        let clock = try #require(options.makeClock(timeZone: tokyo) as? FixedClockService)
        #expect(clock.calendar.timeZone == tokyo)
        let parts = clock.calendar.dateComponents(in: tokyo, from: clock.now())
        #expect(parts.year == 2024 && parts.month == 2 && parts.day == 29)
        #expect(parts.hour == 12 && parts.minute == 0 && parts.second == 0)
        #expect(clock.now() == clock.now())
        #expect(CalendarDay(date: clock.now(), calendar: clock.calendar) == CalendarDay(year: 2024, month: 2, day: 29))
    }

    @Test func sleepSuspendsUntilCancelled() async throws {
        let clock = try #require(FixedClockService(year: 2025, month: 1, day: 1, timeZone: tokyo))
        let sleeper = _Concurrency.Task { try await clock.sleep(for: .milliseconds(1)) }
        // A sleep that returned on its own would make `result` a success and fail the check below.
        try await _Concurrency.Task.sleep(for: .milliseconds(100))
        sleeper.cancel()
        let result = await sleeper.result
        #expect(throws: CancellationError.self) { try result.get() }
    }
}
