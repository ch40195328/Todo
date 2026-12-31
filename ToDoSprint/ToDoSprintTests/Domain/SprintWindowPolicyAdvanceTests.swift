import Foundation
import XCTest
@testable import ToDoSprint

/// `SprintWindowPolicy.advance(_:today:)` and `nextSprint(of:)` (SP TSD 6.1), table-driven with explicit
/// days. 2-week sprints from Sun 30 Dec 2029 (see `RolloverFixtures`).
final class SprintWindowPolicyAdvanceTests: XCTestCase {
    private typealias F = RolloverFixtures

    private struct Row {
        let name: String
        let schedule: SprintSchedule
        let today: CalendarDay
        let expected: SprintSchedule
    }

    private func check(_ rows: [Row], file: StaticString = #filePath, line: UInt = #line) {
        for row in rows {
            XCTAssertEqual(SprintWindowPolicy.advance(row.schedule, today: row.today), row.expected, row.name,
                           file: file, line: line)
        }
    }

    // MARK: nextSprint(of:)

    func test_SP_AC10_nextSprint_startsDayAfterLastDay_withNextLength() {
        // Given sprint 1 (2 weeks) with the next length 3 weeks;
        // When asking for the next sprint;
        // Then it starts Sun 13 Jan, lasts 3 weeks: last day Sat 2 Feb, next start Sun 3 Feb.
        let schedule = F.inSprint1(evaluatedThrough: F.day(2030, 1, 3), nextLength: F.threeWeeks)

        XCTAssertEqual(SprintWindowPolicy.nextSprint(of: schedule),
                       Sprint(start: F.s2Start, length: F.threeWeeks, lastDay: F.day(2030, 2, 2), nextSprintStart: F.day(2030, 2, 3)))
    }

    // MARK: Same sprint (AC-45)

    func test_SP_AC45_advance_insideTheSprint_sameSprint_evaluatedThroughToday() {
        // Given sprint 1 evaluated through Thu 3 Jan;
        // When today is a later day of the same sprint, up to and including its last day Sat 12 Jan;
        // Then the sprint stays sprint 1 and only evaluatedThrough moves to today.
        let schedule = F.inSprint1(evaluatedThrough: F.day(2030, 1, 3))
        check([
            Row(name: "same day", schedule: schedule, today: F.day(2030, 1, 3), expected: schedule),
            Row(name: "next day Fri 4 Jan", schedule: schedule, today: F.day(2030, 1, 4),
                expected: F.inSprint1(evaluatedThrough: F.day(2030, 1, 4))),
            Row(name: "last day Sat 12 Jan (Day 14 of 14, still active)", schedule: schedule, today: F.s1Last,
                expected: F.inSprint1(evaluatedThrough: F.s1Last)),
        ])
    }

    // MARK: Next sprint at midnight (AC-10, AC-45)

    func test_SP_AC10_AC45_advance_dayAfterLastDay_nextSprintStartsAtMidnight_noGap() {
        // Given sprint 1 (Sun 30 Dec to Sat 12 Jan), evaluated through its last day;
        // When today is Sun 13 Jan (local midnight passed);
        // Then sprint 2 is current from Sun 13 Jan to Sat 26 Jan, previousSprintStart is Sun 30 Dec,
        // evaluatedThrough is Sun 13 Jan, and the first sprint start is unchanged.
        check([
            Row(name: "midnight after the last day", schedule: F.inSprint1(evaluatedThrough: F.s1Last), today: F.s2Start,
                expected: F.inSprint2(evaluatedThrough: F.s2Start)),
            Row(name: "a few days into sprint 2", schedule: F.inSprint1(evaluatedThrough: F.s1Last), today: F.day(2030, 1, 16),
                expected: F.inSprint2(evaluatedThrough: F.day(2030, 1, 16))),
            Row(name: "last day of sprint 2, one sprint late", schedule: F.inSprint1(evaluatedThrough: F.day(2030, 1, 3)), today: F.s2Last,
                expected: F.inSprint2(evaluatedThrough: F.s2Last)),
        ])
    }

    func test_SP_AC10_advance_fromSprint2_toSprint3_previousIsSprint2Start() {
        // Given sprint 2 (after one rollover, previous Sun 30 Dec) evaluated through Sat 26 Jan;
        // When today is Sun 27 Jan;
        // Then sprint 3 is current and previousSprintStart becomes Sun 13 Jan.
        let expected = SprintSchedule(firstSprintStart: F.s1Start, currentSprint: F.sprint3, nextLength: F.twoWeeks,
                                      previousSprintStart: F.s2Start, evaluatedThrough: F.s3Start)

        XCTAssertEqual(SprintWindowPolicy.advance(F.inSprint2(evaluatedThrough: F.s2Last), today: F.s3Start), expected)
    }

    // MARK: Missed sprints (AC-41)

    func test_SP_AC41_advance_returnAfter31Days_sprintContainingToday_previousRecorded() {
        // Given 14-day sprints and the app last evaluated on Thu 3 Jan (sprint 1);
        // When it is opened 31 days later, Sun 3 Feb (sprint 2 passed unseen);
        // Then the current sprint is sprint 3 (Sun 27 Jan to Sat 9 Feb), the one containing today,
        // previousSprintStart is sprint 1's start (the old current), no sprint is backfilled.
        let lastSeen = F.day(2030, 1, 3)
        let today = lastSeen.adding(days: 31)
        XCTAssertEqual(today, F.day(2030, 2, 3), "fixture arithmetic")

        XCTAssertEqual(SprintWindowPolicy.advance(F.inSprint1(evaluatedThrough: lastSeen), today: today),
                       F.inSprint3AfterMissingSprint2(evaluatedThrough: today))
    }

    func test_SP_AC41_advance_severalMissed_boundaries() {
        // Given sprint 1 evaluated through Thu 3 Jan;
        // When the app returns on the first and last day of sprint 3, and on the first day of sprint 4;
        // Then the current sprint is the one containing today each time, previous = Sun 30 Dec.
        let schedule = F.inSprint1(evaluatedThrough: F.day(2030, 1, 3))
        let sprint4 = Sprint(start: F.s4Start, length: F.twoWeeks, lastDay: F.day(2030, 2, 23), nextSprintStart: F.day(2030, 2, 24))
        check([
            Row(name: "first day of sprint 3", schedule: schedule, today: F.s3Start,
                expected: F.inSprint3AfterMissingSprint2(evaluatedThrough: F.s3Start)),
            Row(name: "last day of sprint 3", schedule: schedule, today: F.s3Last,
                expected: F.inSprint3AfterMissingSprint2(evaluatedThrough: F.s3Last)),
            Row(name: "first day of sprint 4", schedule: schedule, today: F.s4Start,
                expected: SprintSchedule(firstSprintStart: F.s1Start, currentSprint: sprint4, nextLength: F.twoWeeks,
                                         previousSprintStart: F.s1Start, evaluatedThrough: F.s4Start)),
        ])
    }

    func test_SP_AC41_advance_aYearLater_arithmeticStillContainsToday() {
        // Given sprint 1 evaluated through Thu 3 Jan 2030;
        // When the app returns on Fri 3 Jan 2031;
        // Then the current sprint contains today, starts a whole number of 14-day steps from Sun 30 Dec 2029,
        // and is 2 weeks long.
        let today = F.day(2031, 1, 3)
        let advanced = SprintWindowPolicy.advance(F.inSprint1(evaluatedThrough: F.day(2030, 1, 3)), today: today)

        let sprint = advanced.currentSprint
        XCTAssertLessThanOrEqual(sprint.start, today)
        XCTAssertLessThanOrEqual(today, sprint.lastDay)
        XCTAssertEqual(F.s1Start.days(to: sprint.start) % 14, 0)
        XCTAssertEqual(sprint.length, F.twoWeeks)
        XCTAssertEqual(sprint.start.days(to: sprint.lastDay), 13)
        XCTAssertEqual(sprint.lastDay.adding(days: 1), sprint.nextSprintStart)
        XCTAssertEqual(advanced.previousSprintStart, F.s1Start)
        XCTAssertEqual(advanced.evaluatedThrough, today)
    }

    // MARK: Length change (AC-7 as used by rollover)

    func test_SP_AC10_advance_lengthChange_takesEffectFromNextSprint() {
        // Given sprint 1 (2 weeks) with the next length changed to 3 weeks;
        // When today is the last day Sat 12 Jan; Then sprint 1 keeps 2 weeks and its last day.
        // When today is Sun 13 Jan; Then sprint 2 is 3 weeks: Sun 13 Jan to Sat 2 Feb.
        let schedule = F.inSprint1(evaluatedThrough: F.day(2030, 1, 3), nextLength: F.threeWeeks)
        let threeWeekSprint2 = Sprint(start: F.s2Start, length: F.threeWeeks, lastDay: F.day(2030, 2, 2), nextSprintStart: F.day(2030, 2, 3))
        check([
            Row(name: "last day keeps the old length", schedule: schedule, today: F.s1Last,
                expected: F.inSprint1(evaluatedThrough: F.s1Last, nextLength: F.threeWeeks)),
            Row(name: "next sprint uses the next length", schedule: schedule, today: F.s2Start,
                expected: SprintSchedule(firstSprintStart: F.s1Start, currentSprint: threeWeekSprint2, nextLength: F.threeWeeks,
                                         previousSprintStart: F.s1Start, evaluatedThrough: F.s2Start)),
        ])
    }

    func test_SP_AC41_advance_lengthChange_missedSprints_stepsInNextLength() {
        // Given sprint 1 (2 weeks) with the next length 3 weeks, last evaluated Thu 3 Jan;
        // When the app returns on Sun 10 Feb (21-day sprints from Sun 13 Jan: 13 Jan to 2 Feb, 3 Feb to 23 Feb);
        // Then the current sprint is Sun 3 Feb to Sat 23 Feb, 3 weeks, previous Sun 30 Dec.
        let schedule = F.inSprint1(evaluatedThrough: F.day(2030, 1, 3), nextLength: F.threeWeeks)
        let expectedSprint = Sprint(start: F.day(2030, 2, 3), length: F.threeWeeks, lastDay: F.day(2030, 2, 23), nextSprintStart: F.day(2030, 2, 24))

        XCTAssertEqual(SprintWindowPolicy.advance(schedule, today: F.s4Start),
                       SprintSchedule(firstSprintStart: F.s1Start, currentSprint: expectedSprint, nextLength: F.threeWeeks,
                                      previousSprintStart: F.s1Start, evaluatedThrough: F.s4Start))
    }

    // MARK: Clock set back (AC-42, AC-67)

    func test_SP_AC67_advance_clockSetBackBeforeStart_sprintNeverMovesBack() {
        // Given sprint 2 (Sun 13 Jan to Sat 26 Jan) evaluated through Tue 15 Jan;
        // When the clock is set back to Sat 5 Jan (inside sprint 1's days) or Tue 25 Dec 2029 (before sprint 1);
        // Then the schedule is unchanged: same sprint, same previous start, evaluatedThrough stays Tue 15 Jan.
        let schedule = F.inSprint2(evaluatedThrough: F.day(2030, 1, 15))
        check([
            Row(name: "back into sprint 1's days", schedule: schedule, today: F.day(2030, 1, 5), expected: schedule),
            Row(name: "back before sprint 1", schedule: schedule, today: F.day(2029, 12, 25), expected: schedule),
            Row(name: "back one day inside sprint 2", schedule: schedule, today: F.day(2030, 1, 14), expected: schedule),
        ])
    }

    func test_SP_AC67_clockSetBackBeforeStart_positionReadsDay1_sameLastDay() {
        // Given sprint 2 and the clock set back to Sat 5 Jan;
        // When the position is computed for the unchanged sprint;
        // Then it reads Day 1 of 14 with last day Sat 26 Jan.
        let advanced = SprintWindowPolicy.advance(F.inSprint2(evaluatedThrough: F.day(2030, 1, 15)), today: F.day(2030, 1, 5))

        XCTAssertEqual(SprintWindowPolicy.position(of: advanced.currentSprint, today: F.day(2030, 1, 5)),
                       SprintPosition(dayNumber: 1, lengthInDays: 14, lastDay: F.s2Last))
    }

    func test_SP_AC42_advance_clockSetBackThenForward_rollsOverOnce() {
        // Given sprint 1 evaluated through Fri 11 Jan, then the clock set back to Mon 7 Jan (no change);
        // When the clock returns to Sun 13 Jan;
        // Then sprint 2 is current with previous Sun 30 Dec, exactly as if the clock had never moved.
        let setBack = SprintWindowPolicy.advance(F.inSprint1(evaluatedThrough: F.day(2030, 1, 11)), today: F.day(2030, 1, 7))
        XCTAssertEqual(setBack, F.inSprint1(evaluatedThrough: F.day(2030, 1, 11)))

        XCTAssertEqual(SprintWindowPolicy.advance(setBack, today: F.s2Start), F.inSprint2(evaluatedThrough: F.s2Start))
    }

    // MARK: Idempotent, invariant (AC-10, AC-11)

    func test_SP_AC11_advance_isIdempotent() {
        // Given any schedule and today; When advance runs twice with the same today; Then the second run changes nothing.
        let cases: [(SprintSchedule, CalendarDay)] = [
            (F.inSprint1(evaluatedThrough: F.day(2030, 1, 3)), F.day(2030, 1, 3)),
            (F.inSprint1(evaluatedThrough: F.day(2030, 1, 3)), F.s2Start),
            (F.inSprint1(evaluatedThrough: F.day(2030, 1, 3)), F.day(2030, 2, 3)),
            (F.inSprint1(evaluatedThrough: F.day(2030, 1, 3), nextLength: F.threeWeeks), F.s4Start),
            (F.inSprint2(evaluatedThrough: F.day(2030, 1, 15)), F.day(2030, 1, 5)),
        ]
        for (schedule, today) in cases {
            let once = SprintWindowPolicy.advance(schedule, today: today)
            XCTAssertEqual(SprintWindowPolicy.advance(once, today: today), once, "today \(today)")
        }
    }

    func test_SP_AC10_AC11_dayByDay_exactlyOneSprintPerDay_noGapNoOverlap() {
        // Given sprint 1 on Sun 30 Dec 2029;
        // When the app is opened every day for 120 days;
        // Then each day lies in exactly the current sprint (start <= today <= last day), every sprint starts a
        // whole number of 14-day steps from Sun 30 Dec, and each new sprint starts the day after the old one's last day.
        var schedule = F.inSprint1(evaluatedThrough: F.s1Start)
        for offset in 0..<120 {
            let today = F.s1Start.adding(days: offset)
            let next = SprintWindowPolicy.advance(schedule, today: today)
            let sprint = next.currentSprint
            XCTAssertTrue(sprint.start <= today && today <= sprint.lastDay, "day \(today) not in \(sprint)")
            XCTAssertEqual(F.s1Start.days(to: sprint.start) % 14, 0, "day \(today)")
            if next.currentSprint != schedule.currentSprint {
                XCTAssertEqual(sprint.start, schedule.currentSprint.nextSprintStart, "gap or overlap at \(today)")
                XCTAssertEqual(next.previousSprintStart, schedule.currentSprint.start, "day \(today)")
            }
            XCTAssertEqual(next.firstSprintStart, F.s1Start)
            schedule = next
        }
    }

    // MARK: AC-60 (only the day rule; no card)

    func test_SP_AC60_afterRollover_notTheFirstSprint_day1And2_thenDay3() {
        // Given sprint 1 is the first sprint; When it rolls over to sprint 2 on Sun 13 Jan;
        // Then sprint 2 is not the first sprint, Sun 13 Jan is day 1, Mon 14 Jan day 2 and Tue 15 Jan day 3
        // (the "Plan this sprint" day rule reads these values; no card is part of the schedule).
        let first = F.inSprint1(evaluatedThrough: F.s1Start)
        XCTAssertTrue(first.isFirstSprint)

        let advanced = SprintWindowPolicy.advance(F.inSprint1(evaluatedThrough: F.s1Last), today: F.s2Start)
        XCTAssertFalse(advanced.isFirstSprint)
        XCTAssertEqual(SprintWindowPolicy.position(of: advanced.currentSprint, today: F.s2Start).dayNumber, 1)
        XCTAssertEqual(SprintWindowPolicy.position(of: advanced.currentSprint, today: F.day(2030, 1, 14)).dayNumber, 2)
        XCTAssertEqual(SprintWindowPolicy.position(of: advanced.currentSprint, today: F.day(2030, 1, 15)).dayNumber, 3)
    }
}
