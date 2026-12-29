import Foundation
import XCTest
@testable import ToDoSprint

/// DayFormatter (SP TSD 8): "Sat 12 Jan" and the VoiceOver long form "Saturday 12 January".
/// Dates use the device locale's format (APP-FLOW "Example dates"); the expectations are en_GB, pinned here.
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
            // Given a civil day and the en_GB locale; When formatted short;
            // Then "<Wkd> <d> <Mon>", no leading zero, no year.
            XCTAssertEqual(DayFormatter.short(row.day, locale: Fixtures.gbLocale), row.short, line: row.line)
        }
    }

    func test_SP_AC5_long_voiceOverForm_table() {
        for row in rows {
            // Given a civil day and the en_GB locale; When formatted long; Then "<Weekday> <d> <Month>", no year.
            XCTAssertEqual(DayFormatter.long(row.day, locale: Fixtures.gbLocale), row.long, line: row.line)
        }
    }

    // MARK: Locale (APP-FLOW: "Dates use the device locale's format")

    func test_SP_AC5_otherLocale_changesShortAndLong_keepsDayNumber() {
        // Given Sat 12 Jan 2030, whose en_GB forms are "Sat 12 Jan" and "Saturday 12 January";
        // When formatted with en_US and with de_DE;
        // Then each output differs from the en_GB string (the locale is followed, not ignored)
        // and still shows the day number 12. Exact non-GB strings are left to the system.
        let day = Fixtures.day(2030, 1, 12)
        for identifier in ["en_US", "de_DE"] {
            let locale = Locale(identifier: identifier)
            let short = DayFormatter.short(day, locale: locale)
            let long = DayFormatter.long(day, locale: locale)

            XCTAssertNotEqual(short, "Sat 12 Jan", identifier)
            XCTAssertNotEqual(long, "Saturday 12 January", identifier)
            XCTAssertTrue(short.contains("12"), "\(identifier) short: \(short)")
            XCTAssertTrue(long.contains("12"), "\(identifier) long: \(long)")
        }
    }

    func test_SP_AC5_otherLocale_singleDigitDay_stillShowsDayNumber() {
        // Given Sat 5 Jan 2030; When formatted with en_US;
        // Then it differs from "Sat 5 Jan" / "Saturday 5 January" and still contains "5".
        let day = Fixtures.day(2030, 1, 5)
        let locale = Locale(identifier: "en_US")
        let short = DayFormatter.short(day, locale: locale)
        let long = DayFormatter.long(day, locale: locale)

        XCTAssertNotEqual(short, "Sat 5 Jan")
        XCTAssertNotEqual(long, "Saturday 5 January")
        XCTAssertTrue(short.contains("5"), short)
        XCTAssertTrue(long.contains("5"), long)
    }
}
