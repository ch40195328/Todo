import Foundation
import XCTest
@testable import ToDoSprint

/// `PlanningTotalPolicy` (PL 3.2; AC-25, AC-39, AC-46; PL TSD 6.4; DECISIONS 2026-12-28 P-10, DS-4):
/// next-sprint mode counts only tasks already in the Next sprint section; this-sprint mode counts every task
/// of the active sprint, done ones included. A 10-point task counts 10 and adds the "+". No limit.
final class PlanningTotalPolicyTests: XCTestCase {

    private typealias P = PlanningFixtures

    private func open(_ number: Int, effort: Int) -> ToDoSprint.Task {
        P.task(number, title: "t\(number)", effort: effort)
    }

    private func done(_ number: Int, effort: Int) -> ToDoSprint.Task {
        P.task(number, title: "d\(number)", effort: effort, status: .done(on: P.s2Day2), membership: P.member(P.s2Start))
    }

    /// Next sprint 3h + 2h (carried); this sprint 5h (undecided); none 4h; done in this sprint 1h; completed 6h.
    private var mixed: [PlacedTask] {
        [
            P.placed(open(1, effort: 3), .nextSprint),
            P.placed(P.task(2, title: "carried", effort: 2, membership: P.member(P.s2Start, carried: 1)), .nextSprint),
            P.placed(open(3, effort: 5), .thisSprint),
            P.placed(open(4, effort: 4), .none),
            P.placed(done(5, effort: 1), .doneInThisSprint),
            P.placed(P.task(6, title: "completed", effort: 6, status: .done(on: P.s1Day5)), .completed),
        ]
    }

    func test_PL_AC25_AC39_nextMode_countsOnlyNextSprintTasks_includingCarried_notUndecidedThisSprintTasks() {
        // Given the mixed set; When the next-sprint total is computed;
        // Then it is 5h (3h + 2h carried), without the 5h undecided task of the active sprint, no "+".
        XCTAssertEqual(PlanningTotalPolicy.total(placed: mixed, mode: .planNextSprint), EffortTotal(hours: 5, includesOpenEnded: false))
    }

    func test_PL_AC46_thisMode_countsThisSprintAndDone_notNextOrNone() {
        // Given the mixed set; When the this-sprint total is computed;
        // Then it is 6h (5h open + 1h done), excluding Next sprint, unplaced and completed tasks.
        XCTAssertEqual(PlanningTotalPolicy.total(placed: mixed, mode: .planThisSprint), EffortTotal(hours: 6, includesOpenEnded: false))
    }

    func test_PL_AC46_thisMode_equalsTheMySprintEffortLineTotal() {
        // Given active-sprint tasks 3h and 5h open and 4h and 2h done;
        // When the this-sprint total is computed;
        // Then it equals `SprintEffortPolicy.summary(thisSprint:done:).total` (the "of 14h" of My Sprint).
        let thisSprint = [open(1, effort: 3), open(2, effort: 5)]
        let doneTasks = [done(3, effort: 4), done(4, effort: 2)]
        let placed = thisSprint.map { P.placed($0, .thisSprint) } + doneTasks.map { P.placed($0, .doneInThisSprint) }

        let total = PlanningTotalPolicy.total(placed: placed, mode: .planThisSprint)

        XCTAssertEqual(total, SprintEffortPolicy.summary(thisSprint: thisSprint, done: doneTasks).total)
        XCTAssertEqual(total.hours, 14)
    }

    func test_PL_AC25_nextMode_openEndedTask_countsTen_andSetsPlus() {
        // Given Next sprint tasks of 10 points and 1 point;
        // When the next-sprint total is computed;
        // Then it is 11h with the "+" (DS-4).
        let placed = [P.placed(open(1, effort: 10), .nextSprint), P.placed(open(2, effort: 1), .nextSprint)]

        XCTAssertEqual(PlanningTotalPolicy.total(placed: placed, mode: .planNextSprint), EffortTotal(hours: 11, includesOpenEnded: true))
    }

    func test_PL_AC25_nextMode_openEndedTaskOnlyInThisSprint_noPlus() {
        // Given a 10-point task in the active sprint and a 2-point task in the next sprint;
        // When the next-sprint total is computed;
        // Then it is 2h without "+" (the 10h task is not counted).
        let placed = [P.placed(open(1, effort: 10), .thisSprint), P.placed(open(2, effort: 2), .nextSprint)]

        XCTAssertEqual(PlanningTotalPolicy.total(placed: placed, mode: .planNextSprint), EffortTotal(hours: 2, includesOpenEnded: false))
    }

    func test_PL_AC46_thisMode_openEndedDoneTask_setsPlus() {
        // Given a done 10-point task and an open 2-point task in the active sprint;
        // When the this-sprint total is computed;
        // Then it is 12h with "+".
        let placed = [P.placed(done(1, effort: 10), .doneInThisSprint), P.placed(open(2, effort: 2), .thisSprint)]

        XCTAssertEqual(PlanningTotalPolicy.total(placed: placed, mode: .planThisSprint), EffortTotal(hours: 12, includesOpenEnded: true))
    }

    func test_PL_AC25_emptyOrNothingInTheSlot_isZero() {
        // Given no tasks, or only unplaced tasks;
        // When either total is computed;
        // Then it is 0h.
        XCTAssertEqual(PlanningTotalPolicy.total(placed: [], mode: .planNextSprint), .zero)
        XCTAssertEqual(PlanningTotalPolicy.total(placed: [P.placed(open(1, effort: 3), .none)], mode: .planThisSprint), .zero)
    }

    func test_PL_AC25_noLimit_largeTotalIsTheSum() {
        // Given 30 Next sprint tasks of 9 points; When the next-sprint total is computed; Then it is 270h (no cap).
        let placed = (0..<30).map { P.placed(open(100 + $0, effort: 9), .nextSprint) }

        XCTAssertEqual(PlanningTotalPolicy.total(placed: placed, mode: .planNextSprint), EffortTotal(hours: 270, includesOpenEnded: false))
    }
}
