import Foundation
import XCTest
@testable import ToDoSprint

/// `Sprint.init(start:length:)`: the one place `lastDay = start + days - 1` and
/// `nextSprintStart = start + days` live (back to back sprints, no gap and no overlap; SP 3.3, AC-10, AC-11).
/// Every expected day is written by hand from a real calendar, never computed with the code under test.
final class SprintInitTests: XCTestCase {

    private struct Row {
        let name: String
        let start: CalendarDay
        let weeks: Int
        let lastDay: CalendarDay
        let nextSprintStart: CalendarDay
        let line: UInt
    }

    private let rows: [Row] = [
        // APP-FLOW example calendar: sprint 1 starts Sun 30 Dec 2029 (crosses the year).
        Row(name: "1 week from Sun 30 Dec", start: Fixtures.day(2029, 12, 30), weeks: 1,
            lastDay: Fixtures.day(2030, 1, 5), nextSprintStart: Fixtures.day(2030, 1, 6), line: #line),
        Row(name: "2 weeks from Sun 30 Dec", start: Fixtures.day(2029, 12, 30), weeks: 2,
            lastDay: Fixtures.day(2030, 1, 12), nextSprintStart: Fixtures.day(2030, 1, 13), line: #line),
        Row(name: "3 weeks from Sun 30 Dec", start: Fixtures.day(2029, 12, 30), weeks: 3,
            lastDay: Fixtures.day(2030, 1, 19), nextSprintStart: Fixtures.day(2030, 1, 20), line: #line),
        Row(name: "4 weeks from Sun 30 Dec", start: Fixtures.day(2029, 12, 30), weeks: 4,
            lastDay: Fixtures.day(2030, 1, 26), nextSprintStart: Fixtures.day(2030, 1, 27), line: #line),
        // Inside one month.
        Row(name: "2 weeks from Sun 13 Jan", start: Fixtures.day(2030, 1, 13), weeks: 2,
            lastDay: Fixtures.day(2030, 1, 26), nextSprintStart: Fixtures.day(2030, 1, 27), line: #line),
        // Month boundary: the last day is the month's last day, the next start is the 1st.
        Row(name: "1 week from Fri 25 Jan 2030", start: Fixtures.day(2030, 1, 25), weeks: 1,
            lastDay: Fixtures.day(2030, 1, 31), nextSprintStart: Fixtures.day(2030, 2, 1), line: #line),
        Row(name: "3 weeks from Mon 15 Apr 2030 (30-day month)", start: Fixtures.day(2030, 4, 15), weeks: 3,
            lastDay: Fixtures.day(2030, 5, 5), nextSprintStart: Fixtures.day(2030, 5, 6), line: #line),
        // Leap day 2028.
        Row(name: "1 week ends on leap day 29 Feb 2028", start: Fixtures.day(2028, 2, 23), weeks: 1,
            lastDay: Fixtures.day(2028, 2, 29), nextSprintStart: Fixtures.day(2028, 3, 1), line: #line),
        Row(name: "2 weeks across leap day 2028", start: Fixtures.day(2028, 2, 20), weeks: 2,
            lastDay: Fixtures.day(2028, 3, 4), nextSprintStart: Fixtures.day(2028, 3, 5), line: #line),
        Row(name: "4 weeks from 1 Feb 2028, next start is leap day", start: Fixtures.day(2028, 2, 1), weeks: 4,
            lastDay: Fixtures.day(2028, 2, 28), nextSprintStart: Fixtures.day(2028, 2, 29), line: #line),
        Row(name: "4 weeks starting on leap day 2028", start: Fixtures.day(2028, 2, 29), weeks: 4,
            lastDay: Fixtures.day(2028, 3, 27), nextSprintStart: Fixtures.day(2028, 3, 28), line: #line),
        // Non-leap February (2029) and the century non-leap year 2100.
        Row(name: "1 week from 23 Feb 2029 (no leap day)", start: Fixtures.day(2029, 2, 23), weeks: 1,
            lastDay: Fixtures.day(2029, 3, 1), nextSprintStart: Fixtures.day(2029, 3, 2), line: #line),
        Row(name: "1 week from 23 Feb 2100 (no leap day)", start: Fixtures.day(2100, 2, 23), weeks: 1,
            lastDay: Fixtures.day(2100, 3, 1), nextSprintStart: Fixtures.day(2100, 3, 2), line: #line),
        // Year boundary with 3 weeks.
        Row(name: "3 weeks from 20 Dec 2030", start: Fixtures.day(2030, 12, 20), weeks: 3,
            lastDay: Fixtures.day(2031, 1, 9), nextSprintStart: Fixtures.day(2031, 1, 10), line: #line),
    ]

    func test_SP_AC11_sprintInit_lastDayAndNextStart_table() {
        for row in rows {
            // Given a start day and a length of 1 to 4 weeks;
            // When a Sprint is built from them;
            // Then lastDay is start + 7n - 1, nextSprintStart is the day after lastDay, start and length are kept.
            let sprint = Sprint(start: row.start, length: Fixtures.weeks(row.weeks))

            XCTAssertEqual(sprint.start, row.start, row.name, line: row.line)
            XCTAssertEqual(sprint.length, Fixtures.weeks(row.weeks), row.name, line: row.line)
            XCTAssertEqual(sprint.lastDay, row.lastDay, "lastDay, \(row.name)", line: row.line)
            XCTAssertEqual(sprint.nextSprintStart, row.nextSprintStart, "nextSprintStart, \(row.name)", line: row.line)
        }
    }

    func test_SP_AC11_sprintInit_equalsTheHandWrittenFixture() {
        // Given sprint 1 of the example calendar; When built from Sun 30 Dec 2029 and 2 weeks;
        // Then it equals the hand-written fixture (Sat 12 Jan last day, Sun 13 Jan next start).
        XCTAssertEqual(Sprint(start: Fixtures.sprintOneStart, length: Fixtures.weeks(2)), Fixtures.twoWeekSprintOne())
    }

    func test_SP_AC10_sprintInit_backToBack_noGapNoOverlap() {
        // Given sprint 1 (2 weeks from Sun 30 Dec 2029);
        // When the next sprint is built from its nextSprintStart with 1 week;
        // Then it starts Sun 13 Jan, the day after sprint 1's last day, and ends Sat 19 Jan.
        let first = Sprint(start: Fixtures.sprintOneStart, length: Fixtures.weeks(2))
        let second = Sprint(start: first.nextSprintStart, length: Fixtures.weeks(1))

        XCTAssertEqual(second.start, Fixtures.sprintTwoStart)
        XCTAssertEqual(second.lastDay, Fixtures.day(2030, 1, 19))
        XCTAssertEqual(second.nextSprintStart, Fixtures.day(2030, 1, 20))
    }
}
