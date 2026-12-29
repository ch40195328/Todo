import Foundation
import XCTest
@testable import ToDoSprint

/// DayFormatter (SP TSD 8): "Sat 12 Jan" and the VoiceOver long form "Saturday 12 January".
/// Weekdays checked against a calendar: 30 Dec 2029 Sun, 3 Jan 2030 Thu, 12 Jan 2030 Sat,
/// 13 Jan 2030 Sun, 29 Feb 2028 Tue, 4 Jul 2026 Sat, 1 Jan 2027 Fri.
final class DayFormatterTests: XCTestCase {

    private struct Row {
        let day: CalendarDay
        let short: String
        let long: String
        let line: UInt
    }

    private let rows: [Row] = [
        Row(day: Fixtures.day(2030, 1, 12), short: "Sat 12 Jan", long: "Saturday 12 January", line: #line),
        Row(day: Fixtures.day(2030, 1, 13), short: "Sun 13 Jan", long: "Sunday 13 January", line: #line),
        Row(day: Fixtures.day(2030, 1, 5), short: "Sat 5 Jan", long: "Saturday 5 January", line: #line),
        Row(day: Fixtures.day(2030, 1, 3), short: "Thu 3 Jan", long: "Thursday 3 January", line: #line),
        Row(day: Fixtures.day(2029, 12, 30), short: "Sun 30 Dec", long: "Sunday 30 December", line: #line),
        Row(day: Fixtures.day(2028, 2, 29), short: "Tue 29 Feb", long: "Tuesday 29 February", line: #line),
        Row(day: Fixtures.day(2026, 7, 4), short: "Sat 4 Jul", long: "Saturday 4 July", line: #line),
        Row(day: Fixtures.day(2027, 1, 1), short: "Fri 1 Jan", long: "Friday 1 January", line: #line),
    ]

    func test_SP_AC5_short_weekdayDayMonth_table() {
        for row in rows {
            // Given a civil day; When formatted short; Then "<Wkd> <d> <Mon>", no leading zero, no year.
            XCTAssertEqual(DayFormatter.short(row.day), row.short, line: row.line)
        }
    }

    func test_SP_AC5_long_voiceOverForm_table() {
        for row in rows {
            // Given a civil day; When formatted long; Then "<Weekday> <d> <Month>", no year.
            XCTAssertEqual(DayFormatter.long(row.day), row.long, line: row.line)
        }
    }
}
