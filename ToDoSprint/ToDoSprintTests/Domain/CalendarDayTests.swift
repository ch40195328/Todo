import Foundation
import XCTest
@testable import ToDoSprint

/// CalendarDay: pure civil-day arithmetic (BT TSD 2, SP TSD 6) and the one Date entry point.
final class CalendarDayTests: XCTestCase {

    private struct ShiftRow {
        let from: CalendarDay
        let days: Int
        let expected: CalendarDay
        let line: UInt
    }

    private let shiftRows: [ShiftRow] = [
        ShiftRow(from: Fixtures.day(2029, 12, 30), days: 0, expected: Fixtures.day(2029, 12, 30), line: #line),
        ShiftRow(from: Fixtures.day(2029, 12, 30), days: 13, expected: Fixtures.day(2030, 1, 12), line: #line),
        ShiftRow(from: Fixtures.day(2029, 12, 30), days: 14, expected: Fixtures.day(2030, 1, 13), line: #line),
        ShiftRow(from: Fixtures.day(2026, 12, 31), days: 1, expected: Fixtures.day(2027, 1, 1), line: #line),
        ShiftRow(from: Fixtures.day(2027, 1, 1), days: -1, expected: Fixtures.day(2026, 12, 31), line: #line),
        ShiftRow(from: Fixtures.day(2026, 1, 31), days: 1, expected: Fixtures.day(2026, 2, 1), line: #line),
        ShiftRow(from: Fixtures.day(2026, 4, 30), days: 1, expected: Fixtures.day(2026, 5, 1), line: #line),
        ShiftRow(from: Fixtures.day(2026, 3, 1), days: -1, expected: Fixtures.day(2026, 2, 28), line: #line),
        ShiftRow(from: Fixtures.day(2024, 2, 28), days: 1, expected: Fixtures.day(2024, 2, 29), line: #line),
        ShiftRow(from: Fixtures.day(2024, 2, 29), days: 1, expected: Fixtures.day(2024, 3, 1), line: #line),
        ShiftRow(from: Fixtures.day(2024, 3, 1), days: -1, expected: Fixtures.day(2024, 2, 29), line: #line),
        ShiftRow(from: Fixtures.day(2023, 2, 28), days: 1, expected: Fixtures.day(2023, 3, 1), line: #line),
        ShiftRow(from: Fixtures.day(2000, 2, 28), days: 1, expected: Fixtures.day(2000, 2, 29), line: #line),
        ShiftRow(from: Fixtures.day(1900, 2, 28), days: 1, expected: Fixtures.day(1900, 3, 1), line: #line),
        ShiftRow(from: Fixtures.day(2028, 2, 23), days: 6, expected: Fixtures.day(2028, 2, 29), line: #line),
        ShiftRow(from: Fixtures.day(2026, 1, 1), days: 365, expected: Fixtures.day(2027, 1, 1), line: #line),
        ShiftRow(from: Fixtures.day(2024, 1, 1), days: 366, expected: Fixtures.day(2025, 1, 1), line: #line),
        // US and EU daylight-saving days: civil arithmetic ignores the 23- or 25-hour day.
        ShiftRow(from: Fixtures.day(2026, 3, 7), days: 2, expected: Fixtures.day(2026, 3, 9), line: #line),
        ShiftRow(from: Fixtures.day(2026, 3, 28), days: 2, expected: Fixtures.day(2026, 3, 30), line: #line),
        ShiftRow(from: Fixtures.day(2026, 10, 31), days: 2, expected: Fixtures.day(2026, 11, 2), line: #line),
        ShiftRow(from: Fixtures.day(2026, 12, 29), days: 10_000, expected: Fixtures.day(2054, 5, 16), line: #line),
        ShiftRow(from: Fixtures.day(2026, 12, 29), days: -1_000, expected: Fixtures.day(2024, 4, 3), line: #line),
    ]

    func test_CalendarDay_addingDays_table() {
        for row in shiftRows {
            // Given a civil day; When adding a number of days; Then the result is the Gregorian day that many days away.
            XCTAssertEqual(row.from.adding(days: row.days), row.expected, "adding \(row.days) to \(row.from)", line: row.line)
        }
    }

    func test_CalendarDay_daysTo_isInverseOfAdding_table() {
        for row in shiftRows {
            // Given two days related by adding(days:); When counting days between them; Then it is the same count, negative backwards.
            XCTAssertEqual(row.from.days(to: row.expected), row.days, "\(row.from) to \(row.expected)", line: row.line)
            XCTAssertEqual(row.expected.days(to: row.from), -row.days, "\(row.expected) to \(row.from)", line: row.line)
        }
    }

    func test_CalendarDay_daysTo_sameDay_isZero() {
        // Given one day; When counting days to itself; Then 0.
        let day = Fixtures.day(2030, 1, 3)
        XCTAssertEqual(day.days(to: day), 0)
    }

    private struct OrderRow {
        let lhs: CalendarDay
        let rhs: CalendarDay
        let isLess: Bool
        let line: UInt
    }

    func test_CalendarDay_ordering_table() {
        let rows: [OrderRow] = [
            OrderRow(lhs: Fixtures.day(2026, 12, 31), rhs: Fixtures.day(2027, 1, 1), isLess: true, line: #line),
            OrderRow(lhs: Fixtures.day(2027, 1, 1), rhs: Fixtures.day(2026, 12, 31), isLess: false, line: #line),
            OrderRow(lhs: Fixtures.day(2027, 1, 31), rhs: Fixtures.day(2027, 2, 1), isLess: true, line: #line),
            OrderRow(lhs: Fixtures.day(2027, 2, 1), rhs: Fixtures.day(2027, 1, 31), isLess: false, line: #line),
            OrderRow(lhs: Fixtures.day(2027, 2, 1), rhs: Fixtures.day(2027, 2, 2), isLess: true, line: #line),
            OrderRow(lhs: Fixtures.day(2027, 2, 2), rhs: Fixtures.day(2027, 2, 2), isLess: false, line: #line),
            // Year dominates month and day; month dominates day.
            OrderRow(lhs: Fixtures.day(2026, 12, 31), rhs: Fixtures.day(2027, 1, 30), isLess: true, line: #line),
            OrderRow(lhs: Fixtures.day(2026, 1, 31), rhs: Fixtures.day(2026, 12, 1), isLess: true, line: #line),
            OrderRow(lhs: Fixtures.day(2026, 12, 1), rhs: Fixtures.day(2026, 1, 31), isLess: false, line: #line),
        ]
        for row in rows {
            // Given two days; When compared; Then earlier days sort first, equal days are not less.
            XCTAssertEqual(row.lhs < row.rhs, row.isLess, "\(row.lhs) < \(row.rhs)", line: row.line)
        }
    }

    func test_CalendarDay_sorting_ordersChronologically() {
        // Given days out of order; When sorted; Then chronological.
        let days = [Fixtures.day(2030, 1, 12), Fixtures.day(2029, 12, 30), Fixtures.day(2030, 1, 3)]
        XCTAssertEqual(days.sorted(), [Fixtures.day(2029, 12, 30), Fixtures.day(2030, 1, 3), Fixtures.day(2030, 1, 12)])
    }

    private struct DateRow {
        let instant: Date
        let timeZone: String
        let expected: CalendarDay
        let line: UInt
    }

    func test_CalendarDay_initDate_usesCalendarTimeZone_table() {
        let rows: [DateRow] = [
            // New York, spring forward on Sun 8 Mar 2026 (02:00 EST -> 03:00 EDT, at 07:00 UTC).
            DateRow(instant: Fixtures.utc(2026, 3, 8, 4, 59), timeZone: "America/New_York", expected: Fixtures.day(2026, 3, 7), line: #line),
            DateRow(instant: Fixtures.utc(2026, 3, 8, 5, 0), timeZone: "America/New_York", expected: Fixtures.day(2026, 3, 8), line: #line),
            DateRow(instant: Fixtures.utc(2026, 3, 8, 7, 30), timeZone: "America/New_York", expected: Fixtures.day(2026, 3, 8), line: #line),
            DateRow(instant: Fixtures.utc(2026, 3, 9, 3, 59), timeZone: "America/New_York", expected: Fixtures.day(2026, 3, 8), line: #line),
            DateRow(instant: Fixtures.utc(2026, 3, 9, 4, 0), timeZone: "America/New_York", expected: Fixtures.day(2026, 3, 9), line: #line),
            // New York, fall back on Sun 1 Nov 2026 (02:00 EDT -> 01:00 EST, at 06:00 UTC).
            DateRow(instant: Fixtures.utc(2026, 11, 1, 3, 59), timeZone: "America/New_York", expected: Fixtures.day(2026, 10, 31), line: #line),
            DateRow(instant: Fixtures.utc(2026, 11, 1, 4, 0), timeZone: "America/New_York", expected: Fixtures.day(2026, 11, 1), line: #line),
            DateRow(instant: Fixtures.utc(2026, 11, 2, 4, 59), timeZone: "America/New_York", expected: Fixtures.day(2026, 11, 1), line: #line),
            DateRow(instant: Fixtures.utc(2026, 11, 2, 5, 0), timeZone: "America/New_York", expected: Fixtures.day(2026, 11, 2), line: #line),
            // Auckland (NZDT, UTC+13): already the next day and year.
            DateRow(instant: Fixtures.utc(2026, 12, 31, 10, 59), timeZone: "Pacific/Auckland", expected: Fixtures.day(2026, 12, 31), line: #line),
            DateRow(instant: Fixtures.utc(2026, 12, 31, 11, 0), timeZone: "Pacific/Auckland", expected: Fixtures.day(2027, 1, 1), line: #line),
            // Kolkata (UTC+5:30), a half-hour offset.
            DateRow(instant: Fixtures.utc(2026, 12, 31, 18, 29), timeZone: "Asia/Kolkata", expected: Fixtures.day(2026, 12, 31), line: #line),
            DateRow(instant: Fixtures.utc(2026, 12, 31, 18, 30), timeZone: "Asia/Kolkata", expected: Fixtures.day(2027, 1, 1), line: #line),
            // Los Angeles (PST, UTC-8): still the previous day.
            DateRow(instant: Fixtures.utc(2027, 1, 1, 7, 59), timeZone: "America/Los_Angeles", expected: Fixtures.day(2026, 12, 31), line: #line),
            // UTC itself.
            DateRow(instant: Fixtures.utc(2026, 12, 31, 11, 0), timeZone: "UTC", expected: Fixtures.day(2026, 12, 31), line: #line),
        ]
        for row in rows {
            // Given an instant and a calendar in a time zone; When converted; Then the civil day in that zone.
            let calendar = Fixtures.gregorian(timeZone: row.timeZone)
            XCTAssertEqual(CalendarDay(date: row.instant, calendar: calendar), row.expected, row.timeZone, line: row.line)
        }
    }

    func test_CalendarDay_initDate_nonGregorianCalendar_stillGregorianComponents() {
        // Given a Buddhist calendar (year 2569 for 2026) in Auckland;
        // When converting 31 Dec 2026 11:00 UTC; Then the Gregorian day Fri 1 Jan 2027.
        var calendar = Calendar(identifier: .buddhist)
        calendar.timeZone = TimeZone(identifier: "Pacific/Auckland")!
        XCTAssertEqual(CalendarDay(date: Fixtures.utc(2026, 12, 31, 11, 0), calendar: calendar), Fixtures.day(2027, 1, 1))
    }
}
