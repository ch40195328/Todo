import Foundation
import XCTest
@testable import ToDoSprint

/// TaskOrderingPolicy.bucketOrder (BT TSD 6.5, AC-25): deadline day ascending, Someday last,
/// ties by createdAt ascending, then by id. Firm and Soft are not ordered against each other.
final class TaskOrderingPolicyTests: XCTestCase {

    private typealias F = TasksFixtures

    private func created(_ day: Int, _ hour: Int) -> Date { Fixtures.utc(2030, 1, day, hour) }

    private struct Row {
        let name: String
        let input: [ToDoSprint.Task]
        let expectedTitles: [String]
    }

    func test_BT_AC25_bucketOrder_table() {
        // Given each list of tasks in a scrambled order; When bucketOrder runs; Then the titles come out in order.
        let soft10Early = F.task(1, title: "soft 10 Jan, created 1st", deadline: .soft(F.thu10Jan), createdAt: created(1, 9))
        let firm10Late = F.task(2, title: "firm 10 Jan, created 2nd", deadline: .firm(F.thu10Jan), createdAt: created(2, 9))
        let firm16 = F.task(3, title: "firm 16 Jan", deadline: .firm(F.wed16Jan), createdAt: created(1, 8))
        let soft4 = F.task(4, title: "soft 4 Jan", deadline: .soft(F.tomorrow), createdAt: created(2, 23))
        let somedayOld = F.task(5, title: "someday, created first of all", createdAt: Fixtures.utc(2029, 12, 30, 1))
        let somedayNew = F.task(6, title: "someday, created last", createdAt: created(2, 23))
        let dec31 = F.task(7, title: "firm 31 Dec 2029", deadline: .firm(Fixtures.day(2029, 12, 31)), createdAt: created(2, 0))
        let jan1 = F.task(8, title: "soft 1 Jan 2030", deadline: .soft(Fixtures.day(2030, 1, 1)), createdAt: created(1, 0))
        let feb1 = F.task(9, title: "firm 1 Feb 2030", deadline: .firm(Fixtures.day(2030, 2, 1)), createdAt: created(1, 0))

        let rows: [Row] = [
            Row(name: "empty", input: [], expectedTitles: []),
            Row(name: "one task", input: [firm16], expectedTitles: [firm16.title]),
            Row(name: "soonest deadline first",
                input: [firm16, soft4, firm10Late],
                expectedTitles: [soft4.title, firm10Late.title, firm16.title]),
            Row(name: "Someday last, even when created first",
                input: [somedayOld, firm16],
                expectedTitles: [firm16.title, somedayOld.title]),
            Row(name: "same day: older creation first, Soft before Firm when created earlier",
                input: [firm10Late, soft10Early],
                expectedTitles: [soft10Early.title, firm10Late.title]),
            Row(name: "Somedays among themselves by creation date",
                input: [somedayNew, somedayOld],
                expectedTitles: [somedayOld.title, somedayNew.title]),
            Row(name: "day order, not creation order, across months and the year boundary",
                input: [feb1, jan1, dec31],
                expectedTitles: [dec31.title, jan1.title, feb1.title]),
            Row(name: "full mix",
                input: [somedayNew, firm16, firm10Late, somedayOld, soft4, soft10Early],
                expectedTitles: [soft4.title, soft10Early.title, firm10Late.title, firm16.title,
                                 somedayOld.title, somedayNew.title]),
        ]
        for row in rows {
            XCTAssertEqual(TaskOrderingPolicy.bucketOrder(row.input).map(\.title), row.expectedTitles, row.name)
        }
    }

    func test_BT_AC25_bucketOrder_keepsEveryTaskUnchanged() {
        // Given three tasks; When ordered; Then the result holds exactly the same task values (nothing dropped or altered).
        let input = [F.bookDentist, F.renewPassport, F.callBank]
        let output = TaskOrderingPolicy.bucketOrder(input)
        XCTAssertEqual(output, [F.callBank, F.renewPassport, F.bookDentist])
    }

    func test_BT_AC25_bucketOrder_fullTie_isDeterministicById() {
        // Given three tasks with the same deadline day and the same createdAt, differing only by id;
        // When ordered from every input permutation;
        // Then the output is the same every time (ties broken by id).
        let sameMoment = created(1, 12)
        let a = F.task(11, title: "a", deadline: .firm(F.thu10Jan), createdAt: sameMoment)
        let b = F.task(12, title: "b", deadline: .soft(F.thu10Jan), createdAt: sameMoment)
        let c = F.task(13, title: "c", deadline: .firm(F.thu10Jan), createdAt: sameMoment)
        let permutations: [[ToDoSprint.Task]] = [[a, b, c], [a, c, b], [b, a, c], [b, c, a], [c, a, b], [c, b, a]]
        let reference = TaskOrderingPolicy.bucketOrder(permutations[0]).map(\.id)
        XCTAssertEqual(Set(reference), [a.id, b.id, c.id])
        for permutation in permutations {
            XCTAssertEqual(TaskOrderingPolicy.bucketOrder(permutation).map(\.id), reference,
                           "input \(permutation.map(\.title))")
        }
    }

    func test_BT_AC25_bucketOrder_somedayFullTie_isDeterministicById() {
        // Given two Someday tasks created at the same moment; Then both input orders give the same output.
        let sameMoment = created(1, 12)
        let x = F.task(21, title: "x", createdAt: sameMoment)
        let y = F.task(22, title: "y", createdAt: sameMoment)
        XCTAssertEqual(TaskOrderingPolicy.bucketOrder([x, y]).map(\.id), TaskOrderingPolicy.bucketOrder([y, x]).map(\.id))
    }
}
