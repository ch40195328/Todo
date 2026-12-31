import Foundation
import XCTest
@testable import ToDoSprint

/// Developer checks of the planning Policies and display copy (PL TSD 6, 8.2). The test-engineer's
/// suites are the acceptance tests; these only guard the implementation while it is built.
final class PlanningPolicyDevTests: XCTestCase {
    private typealias F = RolloverFixtures

    private let wed16Jan = F.day(2030, 1, 16)

    func test_window_nextMode_sprint1_isSprint2_fromItsStart() throws {
        let window = try XCTUnwrap(PlanningWindowPolicy.window(
            for: .planNextSprint, schedule: F.inSprint1(evaluatedThrough: F.day(2030, 1, 10)), today: F.day(2030, 1, 10)
        ))
        XCTAssertEqual(window.plannedSprint, F.sprint2)
        XCTAssertEqual(window.firstDay, F.s2Start)
        XCTAssertEqual(window.lastDay, F.s2Last)
        XCTAssertEqual(window.slot, .nextSprint)
        XCTAssertNil(PlanningWindowPolicy.window(
            for: .planThisSprint, schedule: F.inSprint1(evaluatedThrough: F.s1Start), today: F.s1Start
        ))
    }

    func test_window_thisMode_onlyDays1And2_ofSprint2() throws {
        let day2 = F.day(2030, 1, 14)
        let window = try XCTUnwrap(PlanningWindowPolicy.window(
            for: .planThisSprint, schedule: F.inSprint2(evaluatedThrough: day2), today: day2
        ))
        XCTAssertEqual(window.firstDay, day2)
        XCTAssertEqual(window.lastDay, F.s2Last)
        XCTAssertEqual(window.slot, .thisSprint)
        XCTAssertNil(PlanningWindowPolicy.window(for: .planNextSprint, schedule: F.inSprint2(evaluatedThrough: day2), today: day2))
        let day3 = F.day(2030, 1, 15)
        XCTAssertNil(PlanningWindowPolicy.window(for: .planThisSprint, schedule: F.inSprint2(evaluatedThrough: day3), today: day3))
    }

    func test_suggestions_rules_andOrder() throws {
        let window = try nextWindow()
        let softFirst = F.task(1, title: "Soft", deadline: .soft(wed16Jan))
        let firm = F.task(2, title: "Firm", deadline: .firm(wed16Jan))
        let lastDay = F.task(3, title: "Last day", deadline: .firm(F.s2Last))
        let early = F.task(4, title: "Early", deadline: .firm(F.s2Start))
        let excluded = [
            F.task(5, title: "Someday"),
            F.task(6, title: "After", deadline: .firm(F.s3Start)),
            F.task(7, title: "Current sprint", deadline: .firm(F.s1Last)),
            F.task(8, title: "Done", deadline: .firm(wed16Jan), status: .done(on: F.day(2030, 1, 5))),
            F.task(9, title: "In sprint", deadline: .firm(wed16Jan), membership: F.membership(F.s2Start)),
            F.task(10, title: "Expired", deadline: .firm(wed16Jan), expiredOn: wed16Jan),
            skipped(F.task(11, title: "Skipped", deadline: .firm(wed16Jan)), for: F.s2Start),
        ]
        let result = PlanningSuggestionPolicy.suggestions(
            tasks: excluded + [lastDay, softFirst, firm, early], buckets: [F.work, F.home], window: window
        )
        XCTAssertEqual(result.map(\.task.title), ["Early", "Firm", "Soft", "Last day"])
        XCTAssertTrue(result.allSatisfy { $0.placement == .none && $0.bucketName == F.work.name })
    }

    func test_decisions_skipPrunes_undoAcceptClearsMembership() {
        let task = skipped(F.task(1, title: "Tax", deadline: .firm(wed16Jan)), for: F.s1Start)
        let marked = PlanningDecisionPolicy.markSkipped(task, plannedSprintStart: F.s2Start, currentSprintStart: F.s1Start)
        XCTAssertEqual(marked.planningMemory.skipped, [F.s1Start, F.s2Start])
        let later = PlanningDecisionPolicy.markSkipped(marked, plannedSprintStart: F.s3Start, currentSprintStart: F.s2Start)
        XCTAssertEqual(later.planningMemory.skipped, [F.s2Start, F.s3Start])
        XCTAssertNil(PlanningDecisionPolicy.undoSkip(task, plannedSprintStart: F.s3Start))

        var accepted = PlanningDecisionPolicy.markAccepted(task, plannedSprintStart: F.s2Start, currentSprintStart: F.s1Start)
        accepted.sprintMembership = F.membership(F.s2Start)
        let undone = PlanningDecisionPolicy.undoAccept(accepted, plannedSprintStart: F.s2Start)
        XCTAssertNil(undone?.sprintMembership)
        XCTAssertEqual(undone?.planningMemory.accepted, [])
        XCTAssertNil(PlanningDecisionPolicy.undoAccept(task, plannedSprintStart: F.s2Start))
    }

    func test_total_nextCountsNextOnly_thisCountsDone() {
        let ten = F.task(1, title: "Big", effort: 10)
        let placed = [
            PlacedTask(task: F.task(2, title: "A", effort: 3), placement: .nextSprint, bucketName: "Work"),
            PlacedTask(task: ten, placement: .thisSprint, bucketName: "Work"),
            PlacedTask(task: F.task(3, title: "B", effort: 2), placement: .doneInThisSprint, bucketName: "Work"),
            PlacedTask(task: F.task(4, title: "C", effort: 4), placement: .none, bucketName: "Work"),
        ]
        XCTAssertEqual(PlanningTotalPolicy.total(placed: placed, mode: .planNextSprint), EffortTotal(hours: 3, includesOpenEnded: false))
        XCTAssertEqual(PlanningTotalPolicy.total(placed: placed, mode: .planThisSprint), EffortTotal(hours: 12, includesOpenEnded: true))
    }

    func test_toastCopy_andAnnouncement() {
        let id = F.task(1, title: "Tax return").id
        let added = UndoPayload.acceptedSuggestion(taskID: id, title: "Tax return", plannedSprintStart: F.s2Start, slot: .nextSprint)
        let skip = UndoPayload.skippedSuggestion(taskID: id, title: "Tax return", plannedSprintStart: F.s2Start)
        XCTAssertEqual(TransientBarsDisplayMapper.message(for: added), "Added to next sprint")
        XCTAssertEqual(TransientBarsDisplayMapper.message(for: skip), "Skipped “Tax return”")
        XCTAssertEqual(TransientBarsDisplayMapper.restoredText(for: skip), "Tax return, back in suggestions.")
        let bars = [TransientBar(id: TransientBarID(rawValue: UUID()), kind: .undo(added))]
        XCTAssertNil(TransientBarsDisplayMapper.toasts(from: bars).first?.toast.accessibilityAnnouncement)
        XCTAssertEqual(
            UndoInvalidationPolicy.barsEndedByBucketDeletion(bars: bars, bucketID: F.work.id, deletedTaskIDs: [id]),
            bars.map(\.id)
        )
    }

    func test_display_nextMode_summaryAndRow() throws {
        let window = try nextWindow()
        let task = F.task(1, title: "Tax return", deadline: .firm(wed16Jan), effort: 4)
        let snapshot = PlanningSnapshot(
            today: F.day(2030, 1, 10), window: window,
            suggestions: [PlacedTask(task: task, placement: .none, bucketName: "Work")],
            total: EffortTotal(hours: 11, includesOpenEnded: true), hasHandledSuggestions: false, hasAnyTask: true
        )
        let display = PlanningDisplayMapper.display(for: snapshot, inFlight: [], locale: Locale(identifier: "en_GB"))
        XCTAssertEqual(display.summary?.rangeText, "Sun 13 Jan – Sat 26 Jan")
        XCTAssertEqual(display.summary?.totalText, "Next sprint: 11h+")
        XCTAssertEqual(
            display.summary?.accessibilityLabel,
            "Sunday 13 January to Saturday 26 January. Next sprint: 11 plus hours."
        )
        guard case .suggestions(let rows) = display.content else { return XCTFail("no rows") }
        XCTAssertEqual(rows.first?.metaText, "4h · Firm · Due Wed 16 Jan · Work")
        XCTAssertEqual(rows.first?.accessibilityLabel, "Tax return. 4 hours, Firm, due Wednesday 16 January. Work.")
    }

    // MARK: - Helpers

    private func nextWindow() throws -> PlanningWindow {
        try XCTUnwrap(PlanningWindowPolicy.window(
            for: .planNextSprint, schedule: F.inSprint1(evaluatedThrough: F.day(2030, 1, 10)), today: F.day(2030, 1, 10)
        ))
    }

    private func skipped(_ task: ToDoSprint.Task, for start: CalendarDay) -> ToDoSprint.Task {
        var copy = task
        copy.planningMemory.skipped.insert(start)
        return copy
    }
}
