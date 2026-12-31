import Foundation
import XCTest
@testable import ToDoSprint

/// Developer checks of `+Planning` and `+PlanningSupport` over the shared fakes (PL TSD 5.4). The
/// test-engineer's suites are the acceptance tests.
@MainActor
final class CoreInteractorPlanningDevTests: XCTestCase {
    private typealias F = RolloverFixtures

    private let thu10Jan = F.day(2030, 1, 10)
    private let tax = F.task(1, title: "Tax return", deadline: .firm(F.day(2030, 1, 16)), effort: 4)

    func test_accept_joinsNextSprint_marksAccepted_showsToast_streamDropsIt() async throws {
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: thu10Jan), tasks: [tax], today: thu10Jan)
        let recorder = StreamRecorder(rig.interactor.planningUpdates(for: .planNextSprint))
        defer { recorder.cancel() }
        let first = await recorder.waitForValues(1)
        guard case .snapshot(let snapshot)? = first.first else { return XCTFail("no snapshot") }
        XCTAssertEqual(snapshot.suggestions.map(\.task.id), [tax.id])

        try await rig.interactor.acceptSuggestion(tax.id, for: snapshot.window.target)

        let stored = try XCTUnwrap(rig.stored(tax))
        XCTAssertEqual(stored.sprintMembership, F.membership(F.s2Start))
        XCTAssertEqual(stored.planningMemory.accepted, [F.s2Start])
        let bars = await rig.bars.bars()
        XCTAssertEqual(bars.map(\.kind), [.undo(.acceptedSuggestion(
            taskID: tax.id, title: "Tax return", plannedSprintStart: F.s2Start, slot: .nextSprint
        ))])
        let values = await recorder.waitForValues(2)
        guard case .snapshot(let after)? = values.last else { return XCTFail("no second snapshot") }
        XCTAssertTrue(after.suggestions.isEmpty)
        XCTAssertTrue(after.hasHandledSuggestions)
        XCTAssertEqual(after.total, EffortTotal(hours: 4, includesOpenEnded: false))
    }

    func test_skip_thenUndo_backInSuggestions() async throws {
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: thu10Jan), tasks: [tax], today: thu10Jan)
        let target = PlanningTarget(mode: .planNextSprint, plannedSprintStart: F.s2Start)

        try await rig.interactor.skipSuggestion(tax.id, for: target)
        XCTAssertEqual(rig.stored(tax)?.planningMemory.skipped, [F.s2Start])
        XCTAssertNil(rig.stored(tax)?.sprintMembership)
        let tasks = try await rig.tasks.tasks()
        XCTAssertTrue(CoreInteractor.nextSprintSuggestions(
            tasks: tasks, buckets: [F.work], schedule: F.inSprint1(evaluatedThrough: thu10Jan), today: thu10Jan
        ).isEmpty)

        let shown = await rig.bars.bars()
        let bar = try XCTUnwrap(shown.first)
        try await rig.interactor.undo(bar.id)
        XCTAssertEqual(rig.stored(tax)?.planningMemory.skipped, [])
        let afterUndo = await rig.bars.bars()
        XCTAssertTrue(afterUndo.isEmpty)
    }

    func test_acceptWithStaleTarget_throwsPlanningEnded() async {
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: thu10Jan), tasks: [tax], today: thu10Jan)
        let stale = PlanningTarget(mode: .planNextSprint, plannedSprintStart: F.s3Start)
        do {
            try await rig.interactor.acceptSuggestion(tax.id, for: stale)
            XCTFail("expected planningEnded")
        } catch {
            XCTAssertEqual(error as? PlanningError, .planningEnded)
        }
        XCTAssertEqual(rig.tasks.writeCount, 0)
    }

    func test_thisMode_day2ToDay3_emitsEnded() async {
        let day2 = F.day(2030, 1, 14)
        let rig = DayEvaluationRig(schedule: F.inSprint2(evaluatedThrough: day2), tasks: [tax], today: day2)
        let recorder = StreamRecorder(rig.interactor.planningUpdates(for: .planThisSprint))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)
        let day3 = F.day(2030, 1, 15)
        rig.sprints.setSchedule(F.inSprint2(evaluatedThrough: day3))
        rig.day.moveTo(day3)
        let values = await recorder.waitForValues(2)
        XCTAssertEqual(values.last, .ended)
    }

    func test_undoAccept_missingTask_noLongerAvailable() async throws {
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: thu10Jan), tasks: [tax], today: thu10Jan)
        try await rig.interactor.acceptSuggestion(tax.id, for: PlanningTarget(mode: .planNextSprint, plannedSprintStart: F.s2Start))
        try await rig.tasks.delete([tax.id])
        let shown = await rig.bars.bars()
        let bar = try XCTUnwrap(shown.first)
        do {
            try await rig.interactor.undo(bar.id)
            XCTFail("expected noLongerAvailable")
        } catch {
            XCTAssertEqual(error as? UndoError, .noLongerAvailable)
        }
        let remaining = await rig.bars.bars()
        XCTAssertTrue(remaining.isEmpty)
    }
}
