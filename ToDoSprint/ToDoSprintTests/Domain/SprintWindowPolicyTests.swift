import Foundation
import XCTest
@testable import ToDoSprint

/// SprintWindowPolicy (SP TSD 6.1), iteration 0 members. Explicit days, never the real clock.
final class SprintWindowPolicyTests: XCTestCase {

    // MARK: sprint(start:length:)

    private struct SprintRow {
        let start: CalendarDay
        let weeks: Int
        let lastDay: CalendarDay
        let nextSprintStart: CalendarDay
        let line: UInt
    }

    func test_SP_AC10_sprint_lastDayAndNextStart_table() {
        let rows: [SprintRow] = [
            SprintRow(start: Fixtures.day(2029, 12, 30), weeks: 1, lastDay: Fixtures.day(2030, 1, 5), nextSprintStart: Fixtures.day(2030, 1, 6), line: #line),
            SprintRow(start: Fixtures.day(2029, 12, 30), weeks: 2, lastDay: Fixtures.day(2030, 1, 12), nextSprintStart: Fixtures.day(2030, 1, 13), line: #line),
            SprintRow(start: Fixtures.day(2029, 12, 30), weeks: 3, lastDay: Fixtures.day(2030, 1, 19), nextSprintStart: Fixtures.day(2030, 1, 20), line: #line),
            SprintRow(start: Fixtures.day(2029, 12, 30), weeks: 4, lastDay: Fixtures.day(2030, 1, 26), nextSprintStart: Fixtures.day(2030, 1, 27), line: #line),
            // Across a leap day.
            SprintRow(start: Fixtures.day(2028, 2, 23), weeks: 1, lastDay: Fixtures.day(2028, 2, 29), nextSprintStart: Fixtures.day(2028, 3, 1), line: #line),
            // Across a daylight-saving change (US, 8 Mar 2026): dates do not move.
            SprintRow(start: Fixtures.day(2026, 3, 2), weeks: 2, lastDay: Fixtures.day(2026, 3, 15), nextSprintStart: Fixtures.day(2026, 3, 16), line: #line),
        ]
        for row in rows {
            // Given a start and a length; When building the sprint;
            // Then lastDay = start + days - 1 (inclusive) and the next sprint starts the day after, no gap.
            let sprint = SprintWindowPolicy.sprint(start: row.start, length: Fixtures.weeks(row.weeks))
            XCTAssertEqual(sprint.start, row.start, line: row.line)
            XCTAssertEqual(sprint.length, Fixtures.weeks(row.weeks), line: row.line)
            XCTAssertEqual(sprint.lastDay, row.lastDay, line: row.line)
            XCTAssertEqual(sprint.nextSprintStart, row.nextSprintStart, line: row.line)
        }
    }

    // MARK: firstSchedule(today:length:)

    func test_SP_AC2_firstSchedule_defaultTwoWeeks_startsToday() {
        // Given today Sun 30 Dec 2029; When onboarding finishes with 2 weeks;
        // Then sprint 1 runs today to Sat 12 Jan, next length 2 weeks, no previous sprint, evaluated through today.
        let schedule = SprintWindowPolicy.firstSchedule(today: Fixtures.sprintOneStart, length: .default)
        XCTAssertEqual(schedule, Fixtures.firstScheduleTwoWeeks())
        XCTAssertTrue(schedule.isFirstSprint)
    }

    func test_SP_AC3_firstSchedule_otherLengths_startToday_table() {
        let today = Fixtures.day(2030, 1, 3) // Thu 3 Jan 2030, not a Sunday: any weekday starts a sprint.
        let rows: [(weeks: Int, lastDay: CalendarDay, next: CalendarDay)] = [
            (1, Fixtures.day(2030, 1, 9), Fixtures.day(2030, 1, 10)),
            (3, Fixtures.day(2030, 1, 23), Fixtures.day(2030, 1, 24)),
            (4, Fixtures.day(2030, 1, 30), Fixtures.day(2030, 1, 31)),
        ]
        for row in rows {
            // Given today Thu 3 Jan; When onboarding finishes with another length;
            // Then sprint 1 starts today with that length, and later sprints use it too.
            let length = Fixtures.weeks(row.weeks)
            let schedule = SprintWindowPolicy.firstSchedule(today: today, length: length)
            let expected = SprintSchedule(
                firstSprintStart: today,
                currentSprint: Sprint(start: today, length: length, lastDay: row.lastDay, nextSprintStart: row.next),
                nextLength: length,
                previousSprintStart: nil,
                evaluatedThrough: today
            )
            XCTAssertEqual(schedule, expected, "weeks \(row.weeks)")
        }
    }

    // MARK: lengthOptions(today:)

    func test_SP_AC1_lengthOptions_fourOptionsOneToFourWeeks() {
        // Given today Sun 30 Dec 2029; When listing onboarding options;
        // Then 1 to 4 weeks in order, each with the last day of a sprint starting today.
        XCTAssertEqual(SprintWindowPolicy.lengthOptions(today: Fixtures.sprintOneStart), Fixtures.optionsForSprintOneStart())
    }

    func test_SP_AC1_lengthOptions_followToday() {
        // Given today Mon 31 Dec 2029 (a day later); Then every last day moves by one day.
        let expected = [
            SprintLengthOption(length: Fixtures.weeks(1), lastDay: Fixtures.day(2030, 1, 6)),
            SprintLengthOption(length: Fixtures.weeks(2), lastDay: Fixtures.day(2030, 1, 13)),
            SprintLengthOption(length: Fixtures.weeks(3), lastDay: Fixtures.day(2030, 1, 20)),
            SprintLengthOption(length: Fixtures.weeks(4), lastDay: Fixtures.day(2030, 1, 27)),
        ]
        XCTAssertEqual(SprintWindowPolicy.lengthOptions(today: Fixtures.day(2029, 12, 31)), expected)
    }

    // MARK: position(of:today:)

    private struct PositionRow {
        let today: CalendarDay
        let dayNumber: Int
        let line: UInt
    }

    func test_SP_AC5_AC45_position_twoWeekSprint_table() {
        let sprint = Fixtures.twoWeekSprintOne() // Sun 30 Dec 2029 to Sat 12 Jan 2030
        let rows: [PositionRow] = [
            PositionRow(today: Fixtures.day(2029, 12, 30), dayNumber: 1, line: #line),   // first day
            PositionRow(today: Fixtures.day(2029, 12, 31), dayNumber: 2, line: #line),
            PositionRow(today: Fixtures.day(2030, 1, 1), dayNumber: 3, line: #line),     // across the year
            PositionRow(today: Fixtures.day(2030, 1, 3), dayNumber: 5, line: #line),     // AC-5 example
            PositionRow(today: Fixtures.day(2030, 1, 11), dayNumber: 13, line: #line),
            PositionRow(today: Fixtures.day(2030, 1, 12), dayNumber: 14, line: #line),   // AC-45 last day
            // Clamped to the length after the last day (rollover is not this method's job).
            PositionRow(today: Fixtures.day(2030, 1, 13), dayNumber: 14, line: #line),
            PositionRow(today: Fixtures.day(2030, 3, 1), dayNumber: 14, line: #line),
            // Before the start (clock set back, AC-67): reads Day 1.
            PositionRow(today: Fixtures.day(2029, 12, 29), dayNumber: 1, line: #line),
            PositionRow(today: Fixtures.day(2029, 1, 1), dayNumber: 1, line: #line),
        ]
        for row in rows {
            // Given the 2-week sprint 1 and a today; When computing the position;
            // Then "Day N of 14" with N clamped to 1...14 and the last day Sat 12 Jan.
            let position = SprintWindowPolicy.position(of: sprint, today: row.today)
            XCTAssertEqual(position, SprintPosition(dayNumber: row.dayNumber, lengthInDays: 14, lastDay: Fixtures.sprintOneLastDay),
                           "today \(row.today)", line: row.line)
        }
    }

    func test_SP_AC45_position_oneWeekSprint_lastDayIsDaySevenOfSeven() {
        // Given a 1-week sprint Sun 30 Dec to Sat 5 Jan; When today is Sat 5 Jan; Then Day 7 of 7, last day Sat 5 Jan.
        let sprint = Sprint(start: Fixtures.sprintOneStart, length: Fixtures.weeks(1),
                            lastDay: Fixtures.day(2030, 1, 5), nextSprintStart: Fixtures.day(2030, 1, 6))
        XCTAssertEqual(SprintWindowPolicy.position(of: sprint, today: Fixtures.day(2030, 1, 5)),
                       SprintPosition(dayNumber: 7, lengthInDays: 7, lastDay: Fixtures.day(2030, 1, 5)))
    }

    func test_SP_AC5_position_fourWeekSprint_dayTwentyEight() {
        // Given a 4-week sprint Sun 30 Dec to Sat 26 Jan; When today is Sat 26 Jan; Then Day 28 of 28.
        let sprint = Sprint(start: Fixtures.sprintOneStart, length: Fixtures.weeks(4),
                            lastDay: Fixtures.day(2030, 1, 26), nextSprintStart: Fixtures.day(2030, 1, 27))
        XCTAssertEqual(SprintWindowPolicy.position(of: sprint, today: Fixtures.day(2030, 1, 26)),
                       SprintPosition(dayNumber: 28, lengthInDays: 28, lastDay: Fixtures.day(2030, 1, 26)))
    }
}
