import Foundation
import XCTest
@testable import ToDoSprint

/// `PlanningEntryPolicy` and `PlanningWindowPolicy` (PL 3.1, 3.2; PL TSD 6.1; SP TSD 6.7), table-driven
/// with explicit days. "Plan this sprint" exists only on days 1 and 2 of a sprint after the first; never in
/// sprint 1, never from day 3 (DECISIONS 2026-12-28 P-1). Every Sprint is written out by hand.
final class PlanningWindowPolicyTests: XCTestCase {

    private typealias P = PlanningFixtures

    /// One sprint length with its first three sprints, written out by hand from Sun 30 Dec 2029.
    private struct Calendar3 {
        let weeks: Int
        let s1: Sprint
        let s2: Sprint
        let s3: Sprint
    }

    private static func sprint(_ start: CalendarDay, _ weeks: Int, last: CalendarDay, next: CalendarDay) -> Sprint {
        Sprint(start: start, length: Fixtures.weeks(weeks), lastDay: last, nextSprintStart: next)
    }

    private static let calendars: [Calendar3] = [
        Calendar3(weeks: 1,
                  s1: sprint(P.day(2029, 12, 30), 1, last: P.day(2030, 1, 5), next: P.day(2030, 1, 6)),
                  s2: sprint(P.day(2030, 1, 6), 1, last: P.day(2030, 1, 12), next: P.day(2030, 1, 13)),
                  s3: sprint(P.day(2030, 1, 13), 1, last: P.day(2030, 1, 19), next: P.day(2030, 1, 20))),
        Calendar3(weeks: 2,
                  s1: sprint(P.day(2029, 12, 30), 2, last: P.day(2030, 1, 12), next: P.day(2030, 1, 13)),
                  s2: sprint(P.day(2030, 1, 13), 2, last: P.day(2030, 1, 26), next: P.day(2030, 1, 27)),
                  s3: sprint(P.day(2030, 1, 27), 2, last: P.day(2030, 2, 9), next: P.day(2030, 2, 10))),
        Calendar3(weeks: 3,
                  s1: sprint(P.day(2029, 12, 30), 3, last: P.day(2030, 1, 19), next: P.day(2030, 1, 20)),
                  s2: sprint(P.day(2030, 1, 20), 3, last: P.day(2030, 2, 9), next: P.day(2030, 2, 10)),
                  s3: sprint(P.day(2030, 2, 10), 3, last: P.day(2030, 3, 2), next: P.day(2030, 3, 3))),
        Calendar3(weeks: 4,
                  s1: sprint(P.day(2029, 12, 30), 4, last: P.day(2030, 1, 26), next: P.day(2030, 1, 27)),
                  s2: sprint(P.day(2030, 1, 27), 4, last: P.day(2030, 2, 23), next: P.day(2030, 2, 24)),
                  s3: sprint(P.day(2030, 2, 24), 4, last: P.day(2030, 3, 23), next: P.day(2030, 3, 24))),
    ]

    private func scheduleInSprint1(_ calendar: Calendar3, through day: CalendarDay) -> SprintSchedule {
        SprintSchedule(firstSprintStart: calendar.s1.start, currentSprint: calendar.s1,
                       nextLength: Fixtures.weeks(calendar.weeks), previousSprintStart: nil, evaluatedThrough: day)
    }

    private func scheduleInSprint2(_ calendar: Calendar3, through day: CalendarDay) -> SprintSchedule {
        SprintSchedule(firstSprintStart: calendar.s1.start, currentSprint: calendar.s2,
                       nextLength: Fixtures.weeks(calendar.weeks), previousSprintStart: calendar.s1.start,
                       evaluatedThrough: day)
    }

    // MARK: PlanningEntryPolicy (PL AC-27, AC-38; SP AC-60)

    func test_PL_AC27_AC38_entry_everyLength_sprint1_isAlwaysPlanNextSprint() {
        // Given the first sprint of the app, every length;
        // When the entry is read on day 1, day 2, day 3 and the last day;
        // Then it is "Plan next sprint" every time (no "Plan this sprint" in sprint 1).
        for calendar in Self.calendars {
            for today in [calendar.s1.start, calendar.s1.start.adding(days: 1), calendar.s1.start.adding(days: 2), calendar.s1.lastDay] {
                let entry = PlanningEntryPolicy.entry(schedule: scheduleInSprint1(calendar, through: today), today: today)
                XCTAssertEqual(entry, .planNextSprint, "\(calendar.weeks) weeks, \(today)")
            }
        }
    }

    func test_PL_AC27_entry_everyLength_sprint2_day1And2_isPlanThisSprint() {
        // Given sprint 2 (a sprint after the first), every length;
        // When the entry is read on its day 1 and its day 2;
        // Then it is "Plan this sprint".
        for calendar in Self.calendars {
            for today in [calendar.s2.start, calendar.s2.start.adding(days: 1)] {
                let entry = PlanningEntryPolicy.entry(schedule: scheduleInSprint2(calendar, through: today), today: today)
                XCTAssertEqual(entry, .planThisSprint, "\(calendar.weeks) weeks, \(today)")
            }
        }
    }

    func test_PL_AC38_entry_everyLength_sprint2_day3AndLastDay_isPlanNextSprint() {
        // Given sprint 2, every length;
        // When the entry is read on day 3, on the check day and on the last day;
        // Then it is "Plan next sprint" again.
        for calendar in Self.calendars {
            let checkDayOffset = min((calendar.weeks * 7 * 9 + 9) / 10, calendar.weeks * 7 - 1) - 1
            for today in [calendar.s2.start.adding(days: 2), calendar.s2.start.adding(days: checkDayOffset), calendar.s2.lastDay] {
                let entry = PlanningEntryPolicy.entry(schedule: scheduleInSprint2(calendar, through: today), today: today)
                XCTAssertEqual(entry, .planNextSprint, "\(calendar.weeks) weeks, \(today)")
            }
        }
    }

    func test_PL_AC27_entry_clockSetBackBeforeSprintStart_readsDay1_isPlanThisSprint() {
        // Given sprint 2 (Sun 13 Jan) and the clock set back to Fri 11 Jan, so the header reads Day 1
        // (DECISIONS 2026-12-28: Day 1 after a clock change counts as day 1);
        // When the entry is read;
        // Then it is "Plan this sprint".
        let today = P.checkDay
        let schedule = P.inSprint2(evaluatedThrough: P.s2Start)

        XCTAssertEqual(PlanningEntryPolicy.entry(schedule: schedule, today: today), .planThisSprint)
    }

    // MARK: PlanningWindowPolicy, next-sprint mode (PL AC-1, AC-28, AC-33, AC-34)

    func test_PL_AC1_AC28_nextMode_sprint1_everyDay_plansSprint2_fromItsStartToItsLastDay() {
        // Given sprint 1 (2 weeks), today on day 1, day 5, the check day (day 13) and the last day;
        // When the next-sprint window is read;
        // Then it plans sprint 2: Sun 13 Jan to Sat 26 Jan, slot Next sprint, target (next, Sun 13 Jan).
        for today in [P.s1Start, P.s1Day5, P.checkDay, P.s1Last] {
            let window = PlanningWindowPolicy.window(for: .planNextSprint, schedule: P.inSprint1(evaluatedThrough: today), today: today)
            XCTAssertEqual(window, P.nextWindowSprint2, "\(today)")
        }
    }

    func test_PL_AC1_nextMode_everyLength_plansTheNextSprintWithItsOwnDates() {
        // Given sprint 1 of every length, on its last day;
        // When the next-sprint window is read;
        // Then the planned sprint is sprint 2 with first day = its start and last day = its last day.
        for calendar in Self.calendars {
            let today = calendar.s1.lastDay
            let window = PlanningWindowPolicy.window(for: .planNextSprint, schedule: scheduleInSprint1(calendar, through: today), today: today)
            XCTAssertEqual(window, PlanningWindow(
                target: PlanningTarget(mode: .planNextSprint, plannedSprintStart: calendar.s2.start),
                plannedSprint: calendar.s2, firstDay: calendar.s2.start, lastDay: calendar.s2.lastDay, slot: .nextSprint
            ), "\(calendar.weeks) weeks")
        }
    }

    func test_PL_AC1_nextMode_pendingLengthChange_plannedSprintUsesTheNewLength() {
        // Given sprint 1 (2 weeks) with the next length changed to 3 weeks (SP AC-7);
        // When the next-sprint window is read on the check day;
        // Then the planned sprint is Sun 13 Jan to Sat 2 Feb (3 weeks).
        let schedule = P.inSprint1(evaluatedThrough: P.checkDay, nextLength: P.threeWeeks)
        let threeWeekSprint2 = Sprint(start: P.s2Start, length: P.threeWeeks, lastDay: P.day(2030, 2, 2), nextSprintStart: P.day(2030, 2, 3))

        let window = PlanningWindowPolicy.window(for: .planNextSprint, schedule: schedule, today: P.checkDay)

        XCTAssertEqual(window, PlanningWindow(
            target: P.nextTargetSprint2, plannedSprint: threeWeekSprint2,
            firstDay: P.s2Start, lastDay: P.day(2030, 2, 2), slot: .nextSprint
        ))
    }

    func test_PL_AC38_nextMode_sprint2_day1And2_isNil() {
        // Given sprint 2 on its day 1 and day 2 (this-sprint planning is the offer then);
        // When the next-sprint window is read;
        // Then there is none.
        for today in [P.s2Start, P.s2Day2] {
            XCTAssertNil(PlanningWindowPolicy.window(for: .planNextSprint, schedule: P.inSprint2(evaluatedThrough: today), today: today), "\(today)")
        }
    }

    func test_PL_AC27_nextMode_sprint2_day3_plansSprint3() {
        // Given sprint 2 on day 3 (Tue 15 Jan);
        // When the next-sprint window is read;
        // Then it plans sprint 3: Sun 27 Jan to Sat 9 Feb, slot Next sprint.
        let window = PlanningWindowPolicy.window(for: .planNextSprint, schedule: P.inSprint2(evaluatedThrough: P.s2Day3), today: P.s2Day3)

        XCTAssertEqual(window, PlanningWindow(
            target: PlanningTarget(mode: .planNextSprint, plannedSprintStart: P.s3Start),
            plannedSprint: P.sprint3, firstDay: P.s3Start, lastDay: P.s3Last, slot: .nextSprint
        ))
    }

    // MARK: PlanningWindowPolicy, this-sprint mode (PL AC-27, AC-36, AC-38)

    func test_PL_AC27_AC36_thisMode_sprint2_day1And2_fromTodayToTheLastDay_slotThisSprint() {
        // Given sprint 2 on day 1 (Sun 13 Jan) and day 2 (Mon 14 Jan);
        // When the this-sprint window is read;
        // Then the planned sprint is sprint 2, first day = today, last day Sat 26 Jan, slot This sprint.
        for today in [P.s2Start, P.s2Day2] {
            let window = PlanningWindowPolicy.window(for: .planThisSprint, schedule: P.inSprint2(evaluatedThrough: today), today: today)
            XCTAssertEqual(window, P.thisWindowSprint2(today: today), "\(today)")
        }
    }

    func test_PL_AC38_thisMode_sprint1_everyDay_isNil() {
        // Given the first sprint of the app on day 1, day 2, the check day and the last day;
        // When the this-sprint window is read;
        // Then there is none.
        for today in [P.s1Start, P.s1Start.adding(days: 1), P.checkDay, P.s1Last] {
            XCTAssertNil(PlanningWindowPolicy.window(for: .planThisSprint, schedule: P.inSprint1(evaluatedThrough: today), today: today), "\(today)")
        }
    }

    func test_PL_AC38_thisMode_everyLength_sprint2_day3AndLater_isNil() {
        // Given sprint 2 of every length on day 3 and on its last day;
        // When the this-sprint window is read;
        // Then there is none.
        for calendar in Self.calendars {
            for today in [calendar.s2.start.adding(days: 2), calendar.s2.lastDay] {
                XCTAssertNil(PlanningWindowPolicy.window(for: .planThisSprint, schedule: scheduleInSprint2(calendar, through: today), today: today),
                             "\(calendar.weeks) weeks, \(today)")
            }
        }
    }

    func test_PL_AC27_thisMode_everyLength_sprint2_day2_plansTheActiveSprint() {
        // Given sprint 2 of every length on day 2;
        // When the this-sprint window is read;
        // Then it plans sprint 2 from today to its last day, slot This sprint.
        for calendar in Self.calendars {
            let today = calendar.s2.start.adding(days: 1)
            let window = PlanningWindowPolicy.window(for: .planThisSprint, schedule: scheduleInSprint2(calendar, through: today), today: today)
            XCTAssertEqual(window, PlanningWindow(
                target: PlanningTarget(mode: .planThisSprint, plannedSprintStart: calendar.s2.start),
                plannedSprint: calendar.s2, firstDay: today, lastDay: calendar.s2.lastDay, slot: .thisSprint
            ), "\(calendar.weeks) weeks")
        }
    }

    func test_PL_AC27_thisMode_sprint3_day1_isAvailable() {
        // Given sprint 3 reached after sprint 2 (any sprint after the first counts);
        // When the this-sprint window is read on its day 1 (Sun 27 Jan);
        // Then it plans sprint 3 from today to Sat 9 Feb.
        let schedule = SprintSchedule(firstSprintStart: P.s1Start, currentSprint: P.sprint3, nextLength: P.twoWeeks,
                                      previousSprintStart: P.s2Start, evaluatedThrough: P.s3Start)

        let window = PlanningWindowPolicy.window(for: .planThisSprint, schedule: schedule, today: P.s3Start)

        XCTAssertEqual(window, PlanningWindow(
            target: PlanningTarget(mode: .planThisSprint, plannedSprintStart: P.s3Start),
            plannedSprint: P.sprint3, firstDay: P.s3Start, lastDay: P.s3Last, slot: .thisSprint
        ))
    }

    func test_PL_window_containsIsInclusiveOfBothEnds() {
        // Given the next-sprint window Sun 13 Jan to Sat 26 Jan;
        // When days around both ends are checked;
        // Then 13 and 26 Jan are inside, 12 and 27 Jan are not.
        let window = P.nextWindowSprint2
        XCTAssertTrue(window.contains(P.s2Start))
        XCTAssertTrue(window.contains(P.s2Last))
        XCTAssertFalse(window.contains(P.s1Last))
        XCTAssertFalse(window.contains(P.s3Start))
    }
}
