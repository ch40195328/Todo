import Foundation
import XCTest
@testable import ToDoSprint

/// SprintLength: whole weeks 1 to 4, default 2 (SP 3.1, DECISIONS 2026-12-28).
final class SprintLengthTests: XCTestCase {

    func test_SP_AC1_lengthBounds_table() {
        let rows: [(weeks: Int, isValid: Bool, line: UInt)] = [
            (-1, false, #line),
            (0, false, #line),
            (1, true, #line),
            (2, true, #line),
            (3, true, #line),
            (4, true, #line),
            (5, false, #line),
        ]
        for row in rows {
            // Given a number of weeks; When building a SprintLength; Then only 1...4 is accepted.
            let length = SprintLength(weeks: row.weeks)
            XCTAssertEqual(length != nil, row.isValid, "weeks \(row.weeks)", line: row.line)
            if row.isValid {
                XCTAssertEqual(length?.weeks, row.weeks, line: row.line)
            }
        }
    }

    func test_SP_AC1_allowedWeeks_isOneToFour() {
        // Given the entity limit; Then 1...4.
        XCTAssertEqual(SprintLength.allowedWeeks, 1...4)
    }

    func test_SP_AC1_default_isTwoWeeks() {
        // Given no choice; Then the preselected length is 2 weeks, 14 days.
        XCTAssertEqual(SprintLength.default.weeks, 2)
        XCTAssertEqual(SprintLength.default.days, 14)
        XCTAssertEqual(SprintLength(weeks: 2), SprintLength.default)
    }

    func test_SprintLength_days_table() {
        let rows: [(weeks: Int, days: Int)] = [(1, 7), (2, 14), (3, 21), (4, 28)]
        for row in rows {
            // Given a length; Then its days are weeks x 7.
            XCTAssertEqual(Fixtures.weeks(row.weeks).days, row.days, "weeks \(row.weeks)")
        }
    }
}
