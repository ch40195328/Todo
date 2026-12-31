import Foundation
import XCTest
@testable import ToDoSprint

// Track 1 (iteration 1) test support. The iteration 0 helpers in ToDoSprintTests/Support and
// ToDoSprintTests/Fakes sit in folders the project file marks as opaque, so the test target does not
// compile them (see the iteration 1 Track 1 report). These have their own names so both can coexist
// once the project file is fixed.

/// Explicit dates for Track 1 tests; the real clock is never read.
/// Calendar used: Sun 30 Dec 2029 is day 1 of a 2-week sprint ending Sat 12 Jan 2030.
enum Track1 {
    static func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
        CalendarDay(year: year, month: month, day: day)
    }

    /// Every en_GB expectation ("Sat 12 Jan") is written for this locale.
    static let gbLocale = Locale(identifier: "en_GB")

    static func timeZone(_ identifier: String) -> TimeZone {
        guard let zone = TimeZone(identifier: identifier) else {
            preconditionFailure("unknown time zone \(identifier) in a Track 1 fixture")
        }
        return zone
    }

    static func gregorian(timeZone identifier: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone(identifier)
        return calendar
    }

    /// An instant given in UTC.
    static func utc(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0, _ second: Int = 0) -> Date {
        let calendar = gregorian(timeZone: "UTC")
        let components = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second)
        guard let date = calendar.date(from: components) else {
            preconditionFailure("invalid UTC date in a Track 1 fixture")
        }
        return date
    }

    static func weeks(_ weeks: Int) -> SprintLength {
        guard let length = SprintLength(weeks: weeks) else {
            preconditionFailure("SprintLength(weeks: \(weeks)) returned nil in a Track 1 fixture")
        }
        return length
    }

    /// Sun 30 Dec 2029.
    static let sprintOneStart = day(2029, 12, 30)

    /// Sprint 1, 2 weeks: Sun 30 Dec 2029 to Sat 12 Jan 2030, written out by hand.
    static func twoWeekSprintOne() -> Sprint {
        Sprint(start: sprintOneStart, length: weeks(2), lastDay: day(2030, 1, 12), nextSprintStart: day(2030, 1, 13))
    }

    /// Sprint 1, evaluated through its last day, so snapshot gating never hides a day inside it.
    static func scheduleSprintOne() -> SprintSchedule {
        SprintSchedule(
            firstSprintStart: sprintOneStart,
            currentSprint: twoWeekSprintOne(),
            nextLength: weeks(2),
            previousSprintStart: nil,
            evaluatedThrough: day(2030, 1, 12)
        )
    }
}

/// Polls `condition` on the main actor until it holds or `timeout` passes. Uses a test clock, never the app clock.
@MainActor
func track1WaitUntil(timeout: Duration = .seconds(2), _ condition: () -> Bool) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now.advanced(by: timeout)
    while !condition() {
        if clock.now >= deadline { return false }
        try? await _Concurrency.Task.sleep(for: .milliseconds(5))
    }
    return true
}

/// Fails unless `body` throws exactly `expected`.
@MainActor
func track1AssertThrows<E: Error & Equatable, T>(
    _ expected: E,
    file: StaticString = #filePath,
    line: UInt = #line,
    _ body: () async throws -> T
) async {
    do {
        let value = try await body()
        XCTFail("expected \(expected) to be thrown, got \(value)", file: file, line: line)
    } catch let error as E {
        XCTAssertEqual(error, expected, file: file, line: line)
    } catch {
        XCTFail("expected \(expected), got \(error)", file: file, line: line)
    }
}

/// Subscribes to a stream on the main actor and records every value.
@MainActor
final class Track1StreamRecorder<Element: Sendable> {
    private(set) var values: [Element] = []
    private var task: _Concurrency.Task<Void, Never>?

    init(_ stream: AsyncStream<Element>) {
        task = _Concurrency.Task { [weak self] in
            for await value in stream {
                self?.values.append(value)
            }
        }
    }

    /// Waits until at least `count` values arrived (or the timeout passes) and returns what was recorded.
    func waitForValues(_ count: Int, timeout: Duration = .seconds(2)) async -> [Element] {
        _ = await track1WaitUntil(timeout: timeout) { self.values.count >= count }
        return values
    }

    func cancel() {
        task?.cancel()
        task = nil
    }
}
