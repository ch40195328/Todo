import Foundation
import XCTest
@testable import ToDoSprint

/// The Expired order (EX AC-29; EX TSD 6.4; BT TSD 6.5 `deadlineOrderFirmFirst`): deadline day ascending
/// (most overdue first), Someday last, Firm before Soft on the same day, then oldest `createdAt`, then `id`.
/// Plus the two pull-in rules for expired tasks (SP AC-37, EX AC-30; SP TSD 6.3, 6.4).
final class ExpiredOrderingAndPullPolicyTests: XCTestCase {

    private typealias X = ExpiredFixtures
    private typealias F = TasksFixtures

    private func created(_ day: Int, _ hour: Int) -> Date { Fixtures.utc(2030, 1, day, hour) }

    // MARK: TaskOrderingPolicy.deadlineOrderFirmFirst (AC-29)

    func test_EX_AC29_deadlineOrderFirmFirst_table() {
        // Given lists of tasks in a scrambled order;
        // When deadlineOrderFirmFirst runs;
        // Then they come out by date (oldest deadline first), Firm before Soft on a date even when the Soft
        // one is older, then oldest created first, Someday last.
        let soft7Oldest = X.expired(1, title: "soft 7 Jan, created 1st", deadline: .soft(X.mon7Jan), createdAt: created(1, 8))
        let firm7Newest = X.expired(2, title: "firm 7 Jan, created 3rd", deadline: .firm(X.mon7Jan), createdAt: created(3, 8))
        let firm7Middle = X.expired(3, title: "firm 7 Jan, created 2nd", deadline: .firm(X.mon7Jan), createdAt: created(2, 8))
        let soft4 = X.expired(4, title: "soft 4 Jan", deadline: .soft(X.fri4Jan), createdAt: created(3, 23))
        let firm8 = X.expired(5, title: "firm 8 Jan", deadline: .firm(X.yesterday), createdAt: created(1, 1))
        let dec31 = X.expired(6, title: "soft 31 Dec 2029", deadline: .soft(Fixtures.day(2029, 12, 31)), createdAt: created(1, 0))
        let soft7Later = X.expired(7, title: "soft 7 Jan, created 4th", deadline: .soft(X.mon7Jan), createdAt: created(4, 8))
        let someday = X.open(8, title: "someday", deadline: .someday, createdAt: Fixtures.utc(2029, 12, 1, 0))

        let rows: [(name: String, input: [ToDoSprint.Task], expected: [String])] = [
            ("empty", [], []),
            ("most overdue first", [firm8, soft4, dec31],
             [dec31.title, soft4.title, firm8.title]),
            ("same day: Firm before Soft, even when Soft was created first", [soft7Oldest, firm7Newest],
             [firm7Newest.title, soft7Oldest.title]),
            ("same day and type: oldest created first", [firm7Newest, firm7Middle, soft7Later, soft7Oldest],
             [firm7Middle.title, firm7Newest.title, soft7Oldest.title, soft7Later.title]),
            ("Someday last", [someday, firm8], [firm8.title, someday.title]),
            ("everything", [soft7Later, someday, firm8, firm7Newest, soft4, dec31, soft7Oldest, firm7Middle],
             [dec31.title, soft4.title, firm7Middle.title, firm7Newest.title, soft7Oldest.title, soft7Later.title,
              firm8.title, someday.title]),
        ]
        for row in rows {
            XCTAssertEqual(TaskOrderingPolicy.deadlineOrderFirmFirst(row.input).map(\.title), row.expected, row.name)
        }
    }

    func test_EX_AC29_deadlineOrderFirmFirst_fullTie_isDeterministicById_andKeepsEveryTask() {
        // Given three Firm tasks due Mon 7 Jan created at the same instant, in any input order;
        // Then the order is by id (ascending uuid string) every time, and every task comes back unchanged.
        let instant = created(2, 10)
        let a = X.expired(11, title: "a", deadline: .firm(X.mon7Jan), createdAt: instant)
        let b = X.expired(12, title: "b", deadline: .firm(X.mon7Jan), createdAt: instant)
        let c = X.expired(13, title: "c", deadline: .firm(X.mon7Jan), createdAt: instant)
        let expected = [a, b, c].sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }

        for input in [[c, b, a], [b, a, c], [a, c, b]] {
            XCTAssertEqual(TaskOrderingPolicy.deadlineOrderFirmFirst(input), expected)
        }
    }

    func test_EX_AC29_deadlineOrderFirmFirst_noLimit_200Tasks() {
        // Given 200 expired tasks (a long absence); Then all 200 come back, ordered by date.
        let tasks = (0..<200).map { index in
            X.expired(100 + index, title: "task \(index)", deadline: .soft(Fixtures.day(2029, 6, 1).adding(days: index % 150)),
                      createdAt: Fixtures.utc(2029, 5, 1, 0).addingTimeInterval(Double(index)))
        }

        let ordered = TaskOrderingPolicy.deadlineOrderFirmFirst(tasks.reversed())

        XCTAssertEqual(ordered.count, 200)
        XCTAssertEqual(Set(ordered), Set(tasks))
        let days = ordered.compactMap(\.deadline.day)
        XCTAssertEqual(days, days.sorted())
    }

    // MARK: SprintMembershipPolicy.pull rejects an expired task (SP AC-37, EX AC-30)

    func test_EX_AC30_SP_AC37_pull_expiredTask_rejectedForBothSlots_nothingChanged() {
        // Given an expired Firm task (open, no membership, so placement .none);
        // When it is pulled into this sprint or the next sprint;
        // Then the result is .expiredCannotBePulled.
        let inExpired = X.submitExpenses
        let placement = SprintPlacementPolicy.placement(of: inExpired, currentSprint: X.schedule.currentSprint)
        XCTAssertEqual(placement, .none)

        for slot in [SprintSlot.thisSprint, .nextSprint] {
            let result = SprintMembershipPolicy.pull(task: inExpired, placement: placement, slot: slot, schedule: X.schedule)
            XCTAssertEqual(result, .failure(.expiredCannotBePulled), "\(slot)")
        }
    }

    func test_EX_AC30_pull_afterExtension_isAllowedAgain() {
        // Given an expired task extended to Fri 18 Jan (expiredOn cleared);
        // When it is pulled into this sprint; Then it joins sprint 1 with carried count 0.
        var extended = X.submitExpenses
        extended.deadline = .firm(X.fri18Jan)
        extended.expiredOn = nil

        let result = SprintMembershipPolicy.pull(task: extended, placement: .none, slot: .thisSprint, schedule: X.schedule)

        var expected = extended
        expected.sprintMembership = SprintMembership(sprintStart: Fixtures.sprintOneStart, carriedCount: 0)
        XCTAssertEqual(result, .success(.updated(expected)))
    }

    func test_EX_pull_doneAfterExpired_stillDoneCannotBePulled() {
        // Given a task marked done from Expired (done, expiredOn kept, placement .completed);
        // Then pulling it gives .doneCannotBePulled.
        var done = X.submitExpenses
        done.status = .done(on: X.today)
        let placement = SprintPlacementPolicy.placement(of: done, currentSprint: X.schedule.currentSprint)

        XCTAssertEqual(SprintMembershipPolicy.pull(task: done, placement: placement, slot: .thisSprint, schedule: X.schedule),
                       .failure(.doneCannotBePulled))
    }

    // MARK: PullCandidatePolicy excludes expired tasks (SP AC-37, EX AC-30)

    func test_EX_AC30_pullCandidates_excludeExpiredTasks() {
        // Given Work holds an expired task and an open one, Home holds only an expired one;
        // When the picker candidates are built;
        // Then only the open Work task is listed; Home has no section.
        let candidates = PullCandidatePolicy.candidates(
            tasks: [X.submitExpenses, X.callDentist, X.payInvoice],
            buckets: X.allBuckets,
            schedule: X.schedule
        )

        XCTAssertNil(candidates.emptyReason)
        XCTAssertEqual(candidates.sections.map(\.bucket.id), [F.work.id])
        XCTAssertEqual(candidates.sections.flatMap(\.tasks).map(\.task.id), [X.callDentist.id])
    }

    func test_EX_AC30_pullCandidates_emptyReasons_withExpiredTasks() {
        // Given only expired tasks -> .onlyExpired; expired and in-sprint tasks -> .inSprintOrExpired;
        // only in-sprint tasks -> .allInSprint; nothing open -> .noOpenTasks.
        let inSprint = X.open(20, title: "In sprint", deadline: .firm(X.tomorrow),
                              membership: SprintMembership(sprintStart: Fixtures.sprintOneStart, carriedCount: 0))
        let rows: [(tasks: [ToDoSprint.Task], expected: PullEmptyReason, line: UInt)] = [
            ([X.submitExpenses, X.payInvoice], .onlyExpired, #line),
            ([X.submitExpenses, inSprint], .inSprintOrExpired, #line),
            ([inSprint], .allInSprint, #line),
            ([], .noOpenTasks, #line),
        ]
        for row in rows {
            let candidates = PullCandidatePolicy.candidates(tasks: row.tasks, buckets: X.allBuckets, schedule: X.schedule)
            XCTAssertEqual(candidates.sections, [], line: row.line)
            XCTAssertEqual(candidates.emptyReason, row.expected, line: row.line)
        }
    }
}
