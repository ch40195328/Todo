import Foundation
import XCTest
@testable import ToDoSprint

/// `SprintRolloverPolicy.normalize(_:schedule:)` (SP TSD 6.2), table-driven with explicit days.
/// 2-week sprints from Sun 30 Dec 2029 (see `RolloverFixtures`).
final class SprintRolloverPolicyTests: XCTestCase {
    private typealias F = RolloverFixtures

    private struct Row {
        let name: String
        let task: ToDoSprint.Task
        let schedule: SprintSchedule
        let expected: ToDoSprint.Task
    }

    /// Checks each row, and that a second normalize changes nothing (idempotent).
    private func check(_ rows: [Row], file: StaticString = #filePath, line: UInt = #line) {
        for row in rows {
            let once = SprintRolloverPolicy.normalize(row.task, schedule: row.schedule)
            XCTAssertEqual(once, row.expected, row.name, file: file, line: line)
            XCTAssertEqual(SprintRolloverPolicy.normalize(once, schedule: row.schedule), once, "\(row.name): not idempotent",
                           file: file, line: line)
        }
    }

    private let sprint2 = F.inSprint2(evaluatedThrough: F.s2Start)
    private let sprint3Missed = F.inSprint3AfterMissingSprint2(evaluatedThrough: F.day(2030, 2, 3))

    // MARK: Carried (AC-40, AC-41)

    func test_SP_AC40_unfinishedInEndedSprint_carriedWithCountPlusOne() {
        // Given an open task in sprint 1 with no decision, and the schedule rolled over to sprint 2;
        // When normalized; Then it is in sprint 2 (Sun 13 Jan) with its carried count + 1; nothing else changes.
        let fresh = F.task(1, title: "Call bank", deadline: .soft(F.day(2030, 2, 20)), membership: F.membership(F.s1Start))
        let twice = F.task(2, title: "Renew passport", membership: F.membership(F.s1Start, carried: 2))
        check([
            Row(name: "never carried -> Carried once", task: fresh, schedule: sprint2,
                expected: F.with(fresh, membership: F.membership(F.s2Start, carried: 1))),
            Row(name: "carried 2 times -> 3 times", task: twice, schedule: sprint2,
                expected: F.with(twice, membership: F.membership(F.s2Start, carried: 3))),
        ])
    }

    func test_SP_AC41_missedSprints_unfinishedCarriedOnce_notOncePerSprint() {
        // Given an open task in sprint 1 and the app reopened in sprint 3 (sprint 2 passed unseen; previous = sprint 1);
        // When normalized; Then it is in sprint 3 (Sun 27 Jan) with count + 1 once, not + 2.
        let task = F.task(1, title: "Call bank", membership: F.membership(F.s1Start))
        let carried = F.task(2, title: "Book dentist", membership: F.membership(F.s1Start, carried: 1))
        check([
            Row(name: "count 0 -> 1", task: task, schedule: sprint3Missed,
                expected: F.with(task, membership: F.membership(F.s3Start, carried: 1))),
            Row(name: "count 1 -> 2", task: carried, schedule: sprint3Missed,
                expected: F.with(carried, membership: F.membership(F.s3Start, carried: 2))),
        ])
    }

    // MARK: Passed Next sprint section (AC-57)

    func test_SP_AC57_taskInPassedNextSprintSection_movesIn_countKept() {
        // Given sprint 1 had tasks in its Next sprint section (membership Sun 13 Jan = sprint 2), and sprint 2
        // passed unseen; When normalized for sprint 3;
        // Then each task is in sprint 3 and is not marked carried; an earlier count is kept as it was.
        let planned = F.task(1, title: "Call bank", membership: F.membership(F.s2Start))
        let carriedInCheck = F.task(2, title: "Renew passport", membership: F.membership(F.s2Start, carried: 2))
        check([
            Row(name: "count 0 stays 0", task: planned, schedule: sprint3Missed,
                expected: F.with(planned, membership: F.membership(F.s3Start, carried: 0))),
            Row(name: "count 2 stays 2", task: carriedInCheck, schedule: sprint3Missed,
                expected: F.with(carriedInCheck, membership: F.membership(F.s3Start, carried: 2))),
        ])
    }

    func test_SP_AC33_normalRollover_nextSprintTask_becomesThisSprint_unchanged() {
        // Given a task in sprint 1's Next sprint section (Sun 13 Jan) and a normal rollover to sprint 2;
        // When normalized; Then it is unchanged: already in the current sprint, not carried.
        // And a task placed in the new Next sprint section (Sun 27 Jan) is unchanged too.
        let next = F.task(1, title: "Call bank", membership: F.membership(F.s2Start))
        let nextCarried = F.task(2, title: "Renew passport", membership: F.membership(F.s2Start, carried: 1))
        let newNext = F.task(3, title: "Book dentist", membership: F.membership(F.s3Start))
        check([
            Row(name: "in the current sprint", task: next, schedule: sprint2, expected: next),
            Row(name: "carried in the check, count kept", task: nextCarried, schedule: sprint2, expected: nextCarried),
            Row(name: "in the new Next sprint section", task: newNext, schedule: sprint2, expected: newNext),
        ])
    }

    // MARK: Left as they are (AC-32, AC-15, BT AC-36, expired)

    func test_SP_AC32_doneTaskOfEndedSprint_untouched_leavesMySprint() {
        // Given a task done on Sat 5 Jan in sprint 1; When normalized for sprint 2;
        // Then it is unchanged (its membership still names sprint 1, so it is no longer in Done).
        let done = F.task(1, title: "Call bank", status: .done(on: F.day(2030, 1, 5)), membership: F.membership(F.s1Start))
        let doneCarried = F.task(2, title: "Renew passport", status: .done(on: F.day(2030, 1, 6)), membership: F.membership(F.s1Start, carried: 1))
        check([
            Row(name: "done", task: done, schedule: sprint2, expected: done),
            Row(name: "done after a carry", task: doneCarried, schedule: sprint2, expected: doneCarried),
            Row(name: "done, several sprints missed", task: done, schedule: sprint3Missed, expected: done),
        ])
        XCTAssertEqual(SprintPlacementPolicy.placement(of: SprintRolloverPolicy.normalize(done, schedule: sprint2),
                                                       currentSprint: F.sprint2), .completed)
    }

    func test_SP_AC15_taskInNoSprint_untouched() {
        // Given open tasks in no sprint (with and without a deadline); When normalized after a rollover;
        // Then they stay in no sprint: the app never adds tasks on its own.
        let someday = F.task(1, title: "Call bank")
        let dated = F.task(2, title: "Renew passport", deadline: .firm(F.day(2030, 1, 20)))
        check([
            Row(name: "someday", task: someday, schedule: sprint2, expected: someday),
            Row(name: "deadline inside the new sprint", task: dated, schedule: sprint2, expected: dated),
            Row(name: "several sprints missed", task: someday, schedule: sprint3Missed, expected: someday),
        ])
    }

    func test_BT_AC36_doneOutsideASprint_untouched() {
        // Given a task marked done while in no sprint; When normalized after a rollover;
        // Then it is unchanged and stays completed (it never reappears).
        let done = F.task(1, title: "Call bank", status: .done(on: F.day(2030, 1, 4)))
        check([Row(name: "done in no sprint", task: done, schedule: sprint2, expected: done)])
        XCTAssertEqual(SprintPlacementPolicy.placement(of: done, currentSprint: F.sprint2), .completed)
    }

    func test_SP_AC36_expiredTask_untouched() {
        // Given a task in Expired (expiredOn set); When normalized after a rollover;
        // Then it is unchanged: an expired task is never carried.
        let expired = F.task(1, title: "Call bank", deadline: .firm(F.day(2030, 1, 10)), expiredOn: F.day(2030, 1, 10))
        let expiredWithStaleMembership = F.task(2, title: "Renew passport", deadline: .soft(F.day(2030, 1, 11)),
                                                membership: F.membership(F.s1Start), expiredOn: F.day(2030, 1, 11))
        check([
            Row(name: "expired, no membership", task: expired, schedule: sprint2, expected: expired),
            Row(name: "expired, membership names the ended sprint", task: expiredWithStaleMembership, schedule: sprint2,
                expected: expiredWithStaleMembership),
        ])
    }

    func test_SP_AC41_normalize_keepsEverythingButMembership() {
        // Given a carried task with a title, effort 10, a Firm deadline, a bucket, offer memory and createdAt;
        // When normalized; Then only sprintMembership changes.
        var task = F.task(7, title: "Plan offsite", deadline: .firm(F.day(2030, 3, 1)), membership: F.membership(F.s1Start),
                          bucket: F.home, effort: 10)
        task.ignoredSprintOfferDays = [F.day(2030, 1, 4)]

        let normalized = SprintRolloverPolicy.normalize(task, schedule: sprint2)

        XCTAssertEqual(normalized, F.with(task, membership: F.membership(F.s2Start, carried: 1)))
    }
}
