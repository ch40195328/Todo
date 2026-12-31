import Foundation
import XCTest
@testable import ToDoSprint

/// NinetyPercentPolicy (SC TSD 7.1; SC AC-25, AC-38, AC-2), table-driven with explicit days.
final class NinetyPercentPolicyTests: XCTestCase {
    typealias W = WrapUpFixtures

    private struct Row {
        let sprint: Sprint
        let checkDayNumber: Int
        let checkDay: CalendarDay
        let dayBefore: CalendarDay
        let dayAfterCheck: CalendarDay
    }

    /// Every allowed length, sprint 1 from Sun 30 Dec 2029.
    private let rows: [Row] = [
        Row(sprint: W.oneWeekSprint, checkDayNumber: 6, checkDay: W.day(2030, 1, 4),
            dayBefore: W.day(2030, 1, 3), dayAfterCheck: W.day(2030, 1, 5)),
        Row(sprint: W.twoWeekSprint, checkDayNumber: 13, checkDay: W.day(2030, 1, 11),
            dayBefore: W.day(2030, 1, 10), dayAfterCheck: W.day(2030, 1, 12)),
        Row(sprint: W.threeWeekSprint, checkDayNumber: 19, checkDay: W.day(2030, 1, 17),
            dayBefore: W.day(2030, 1, 16), dayAfterCheck: W.day(2030, 1, 18)),
        Row(sprint: W.fourWeekSprint, checkDayNumber: 26, checkDay: W.day(2030, 1, 24),
            dayBefore: W.day(2030, 1, 23), dayAfterCheck: W.day(2030, 1, 25)),
    ]

    func test_SC_AC38_checkDayNumber_7_14_21_28_days_is_6_13_19_26() {
        // Given a 7-, 14-, 21- and 28-day sprint; When the check day number is determined;
        // Then it is day 6, 13, 19 and 26.
        for row in rows {
            XCTAssertEqual(NinetyPercentPolicy.checkDayNumber(for: row.sprint.length), row.checkDayNumber,
                           "\(row.sprint.length.days)-day sprint")
        }
    }

    func test_SC_AC38_everyAllowedLength_checkDayIsBeforeTheLastDay() {
        // Given every allowed length (1 to 4 weeks); When the check day number is determined;
        // Then it is below the length in days, so the check day is never the last day.
        for weeks in SprintLength.allowedWeeks {
            let length = Fixtures.weeks(weeks)
            let number = NinetyPercentPolicy.checkDayNumber(for: length)
            XCTAssertLessThan(number, length.days, "\(weeks) weeks")
            XCTAssertGreaterThan(number, 2, "\(weeks) weeks: the check day is never day 1 or 2 (PL AC-27)")
        }
    }

    func test_SC_AC38_checkDay_isThatDayOfTheSprint() {
        // Given sprint 1 from Sun 30 Dec 2029 of each length; When its check day is determined;
        // Then Fri 4 Jan (1 week), Fri 11 Jan (2), Thu 17 Jan (3), Thu 24 Jan (4).
        for row in rows {
            XCTAssertEqual(NinetyPercentPolicy.checkDay(of: row.sprint), row.checkDay, "\(row.sprint.length.days)-day sprint")
        }
    }

    func test_SC_AC38_checkDay_laterSprintAcrossMonthBoundary() {
        // Given sprint 2 (Sun 13 Jan to Sat 26 Jan 2030) and a 1-week sprint from Mon 28 Jan 2030;
        // When the check day is determined; Then Fri 25 Jan and Sat 2 Feb.
        XCTAssertEqual(NinetyPercentPolicy.checkDay(of: RolloverFixtures.sprint2), W.sprint2CheckDay)
        let crossing = Sprint(start: W.day(2030, 1, 28), length: Fixtures.weeks(1),
                              lastDay: W.day(2030, 2, 3), nextSprintStart: W.day(2030, 2, 4))
        XCTAssertEqual(NinetyPercentPolicy.checkDay(of: crossing), W.day(2030, 2, 2))
    }

    func test_SC_AC25_checkDay_usesTheActiveSprintsOwnLength_notAPendingNextLength() {
        // Given a 2-week sprint 1 whose schedule already holds a pending 1-week (or 4-week) next length;
        // When the check day of the active sprint is determined;
        // Then it is still Fri 11 Jan (day 13 of 14), never day 6 or 26.
        for pending in [Fixtures.weeks(1), Fixtures.weeks(4)] {
            let schedule = W.sprint1(evaluatedThrough: W.checkDay, nextLength: pending)
            XCTAssertEqual(NinetyPercentPolicy.checkDay(of: schedule.currentSprint), W.checkDay)
            XCTAssertFalse(NinetyPercentPolicy.isInCheckPeriod(schedule.currentSprint, today: W.day(2030, 1, 4)))
            XCTAssertTrue(NinetyPercentPolicy.isInCheckPeriod(schedule.currentSprint, today: W.checkDay))
        }
    }

    func test_SC_AC2_isInCheckPeriod_beforeOnAndAfterTheCheckDay_lastDay_dayAfter() {
        // Given each length; When today is the first day, the day before the check day, the check day,
        // the day after it, the last day and the day after the last day;
        // Then only the check day through the last day are in the check period.
        for row in rows {
            let sprint = row.sprint
            let label = "\(sprint.length.days)-day sprint"
            XCTAssertFalse(NinetyPercentPolicy.isInCheckPeriod(sprint, today: sprint.start), "\(label): first day")
            XCTAssertFalse(NinetyPercentPolicy.isInCheckPeriod(sprint, today: row.dayBefore), "\(label): day before")
            XCTAssertTrue(NinetyPercentPolicy.isInCheckPeriod(sprint, today: row.checkDay), "\(label): check day")
            XCTAssertTrue(NinetyPercentPolicy.isInCheckPeriod(sprint, today: row.dayAfterCheck), "\(label): after check day")
            XCTAssertTrue(NinetyPercentPolicy.isInCheckPeriod(sprint, today: sprint.lastDay), "\(label): last day")
            XCTAssertFalse(NinetyPercentPolicy.isInCheckPeriod(sprint, today: sprint.nextSprintStart), "\(label): day after last")
        }
    }

    func test_SC_AC2_isInCheckPeriod_clockBeforeTheSprintStart_isFalse() {
        // Given sprint 1 starting Sun 30 Dec 2029; When today is Fri 28 Dec 2029 (clock set back);
        // Then it is not in the check period.
        XCTAssertFalse(NinetyPercentPolicy.isInCheckPeriod(W.twoWeekSprint, today: W.day(2029, 12, 28)))
    }
}
