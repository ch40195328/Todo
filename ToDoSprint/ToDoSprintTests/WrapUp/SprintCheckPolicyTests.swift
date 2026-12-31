import Foundation
import XCTest
@testable import ToDoSprint

/// SprintCheckPolicy (SC TSD 7.2; SC AC-3, AC-31): what counts as undecided. Table-driven.
final class SprintCheckPolicyTests: XCTestCase {
    typealias W = WrapUpFixtures
    typealias F = RolloverFixtures

    func test_SC_AC3_isUndecided_onlyOpenTaskInThisSprint() {
        // Given a task with each placement; When the check asks whether it is undecided;
        // Then only an open task placed in this sprint is.
        let open = W.callBank
        let done = W.with(W.callBank, status: .done(on: W.checkDay))
        let rows: [(ToDoSprint.Task, SprintPlacement, Bool, String)] = [
            (open, .thisSprint, true, "open, this sprint"),
            (W.waterPlants, .nextSprint, false, "open, Next sprint section"),
            (W.payRent, .none, false, "open, no sprint"),
            (done, .doneInThisSprint, false, "done, Done section"),
            (W.with(W.payRent, status: .done(on: W.checkDay)), .completed, false, "done outside a sprint"),
        ]
        for (task, placement, expected, label) in rows {
            XCTAssertEqual(SprintCheckPolicy.isUndecided(task, placement: placement), expected, label)
        }
    }

    func test_SC_AC3_isUndecided_doneTaskReportedAsThisSprint_isNotUndecided() {
        // Given a done task paired with the placement .thisSprint (inconsistent input);
        // When the check asks; Then it is not undecided (status must be open).
        let done = W.with(W.callBank, status: .done(on: W.checkDay))
        XCTAssertFalse(SprintCheckPolicy.isUndecided(done, placement: .thisSprint))
    }

    func test_SC_AC31_isUndecided_expiredTask_isNotUndecided_evenIfReportedInThisSprint() {
        // Given an open task with expiredOn set (defensive: expiry clears membership), placed .thisSprint;
        // When the check asks; Then it is not undecided.
        var expired = W.callBank
        expired.expiredOn = W.day(2030, 1, 2)
        XCTAssertFalse(SprintCheckPolicy.isUndecided(expired, placement: .thisSprint))
    }

    func test_SC_AC3_undecided_keepsOnlyUndecided_inInputOrder() {
        // Given placed tasks of every kind, mixed; When the undecided ones are taken;
        // Then exactly the open This-sprint ones remain, in the order given (ordering is CoreInteractor's).
        let done = W.with(W.bookDentist, status: .done(on: W.day(2030, 1, 7)))
        let input = [
            W.placed(W.renewPassport, .thisSprint),
            W.placed(done, .doneInThisSprint),
            W.placed(W.waterPlants, .nextSprint, bucket: F.home),
            W.placed(W.fixBike, .thisSprint, bucket: F.home),
            W.placed(W.payRent, .none, bucket: F.home),
            W.placed(W.submitExpenses, .none),
            W.placed(W.callBank, .thisSprint),
        ]

        let result = SprintCheckPolicy.undecided(input)

        XCTAssertEqual(result, [
            W.placed(W.renewPassport, .thisSprint),
            W.placed(W.fixBike, .thisSprint, bucket: F.home),
            W.placed(W.callBank, .thisSprint),
        ])
    }

    func test_SC_AC3_undecided_noTasks_isEmpty() {
        // Given no placed tasks; Then nothing is undecided.
        XCTAssertEqual(SprintCheckPolicy.undecided([]), [])
    }

    func test_SC_AC15_undecided_allDone_isEmpty() {
        // Given a sprint whose tasks are all done; Then nothing is undecided (the check is not offered).
        let done1 = W.with(W.callBank, status: .done(on: W.checkDay))
        let done2 = W.with(W.fixBike, status: .done(on: W.checkDay))
        XCTAssertEqual(SprintCheckPolicy.undecided([W.placed(done1, .doneInThisSprint),
                                                    W.placed(done2, .doneInThisSprint, bucket: F.home)]), [])
    }
}
