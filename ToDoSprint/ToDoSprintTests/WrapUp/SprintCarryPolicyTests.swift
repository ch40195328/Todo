import Foundation
import XCTest
@testable import ToDoSprint

/// SprintCarryPolicy (SC TSD 7.3, 7.5; SC AC-6, AC-19, AC-29): carry into the next sprint with count + 1.
final class SprintCarryPolicyTests: XCTestCase {
    typealias W = WrapUpFixtures
    typealias F = RolloverFixtures

    private let schedule = WrapUpFixtures.sprint1(evaluatedThrough: WrapUpFixtures.checkDay)

    func test_SC_AC6_carry_neverCarried_movesToNextSprintStart_countOne() {
        // Given an open, never-carried task in sprint 1 (next sprint starts Sun 13 Jan);
        // When it is carried; Then its membership is Sun 13 Jan with carried count 1.
        let result = SprintCarryPolicy.carry(W.callBank, placement: .thisSprint, schedule: schedule)

        XCTAssertEqual(try result.get().sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 1))
    }

    func test_SC_AC29_carry_carriedTwice_countThree_noLimit() {
        // Given a task carried twice; When it is carried again; Then the count is 3 (no limit, no flag).
        let result = SprintCarryPolicy.carry(W.fixBike, placement: .thisSprint, schedule: schedule)

        XCTAssertEqual(try result.get().sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 3))
    }

    func test_SC_AC29_carry_highCount_stillCarries() {
        // Given a task carried 9 times; When it is carried again; Then count 10, nothing rejects it.
        let often = F.with(W.callBank, membership: F.membership(F.s1Start, carried: 9))
        let result = SprintCarryPolicy.carry(often, placement: .thisSprint, schedule: schedule)

        XCTAssertEqual(try result.get().sprintMembership?.carriedCount, 10)
    }

    func test_SC_AC6_AC19_carry_changesOnlyTheMembership() {
        // Given a Soft task (3h, due Fri 1 Mar, Work) with a planning memory; When it is carried;
        // Then title, effort, deadline type and date, bucket, status, expiry, offer and planning memory,
        // id and creation date are all unchanged: only the membership differs.
        var task = W.renewPassport
        task.planningMemory = PlanningMemory(skipped: [F.s2Start], accepted: [])
        task.ignoredSprintOfferDays = [W.day(2030, 3, 1)]

        let carried = try? SprintCarryPolicy.carry(task, placement: .thisSprint, schedule: schedule).get()

        var expected = task
        expected.sprintMembership = SprintMembership(sprintStart: F.s2Start, carriedCount: 1)
        XCTAssertEqual(carried, expected)
        XCTAssertEqual(carried?.deadline, .soft(W.day(2030, 3, 1)))
    }

    func test_SC_AC6_carry_usesTheCurrentSprintsNextStart_inALaterSprint() {
        // Given sprint 2 is current (next sprint starts Sun 27 Jan) and a task in sprint 2 carried once;
        // When it is carried; Then membership Sun 27 Jan, count 2.
        let sprint2 = F.inSprint2(evaluatedThrough: W.sprint2CheckDay)
        let task = F.with(W.callBank, membership: F.membership(F.s2Start, carried: 1))

        let result = SprintCarryPolicy.carry(task, placement: .thisSprint, schedule: sprint2)

        XCTAssertEqual(try result.get().sprintMembership, SprintMembership(sprintStart: F.s3Start, carriedCount: 2))
    }

    func test_SC_AC6_carry_rejectsEveryPlacementButThisSprint() {
        // Given a task in the Next sprint section, in no sprint, done in this sprint or done outside a sprint;
        // When it is carried; Then .noLongerUndecided (the only way from this sprint to the next is the check).
        let done = W.with(W.callBank, status: .done(on: W.checkDay))
        let rows: [(ToDoSprint.Task, SprintPlacement, String)] = [
            (W.waterPlants, .nextSprint, "Next sprint section"),
            (W.payRent, .none, "no sprint"),
            (done, .doneInThisSprint, "done in this sprint"),
            (W.with(W.payRent, status: .done(on: W.checkDay)), .completed, "done outside a sprint"),
        ]
        for (task, placement, label) in rows {
            XCTAssertEqual(SprintCarryPolicy.carry(task, placement: placement, schedule: schedule),
                           .failure(.noLongerUndecided), label)
        }
    }

    func test_SC_AC5_carry_rejectsADoneTask_evenIfReportedInThisSprint() {
        // Given a done task paired with .thisSprint (inconsistent input); When it is carried;
        // Then .noLongerUndecided ("this sprint and open" only).
        let done = W.with(W.callBank, status: .done(on: W.checkDay))
        XCTAssertEqual(SprintCarryPolicy.carry(done, placement: .thisSprint, schedule: schedule), .failure(.noLongerUndecided))
    }
}
