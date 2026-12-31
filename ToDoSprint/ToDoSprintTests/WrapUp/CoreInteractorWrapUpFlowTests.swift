import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+WrapUpFlow (SC TSD 6.6): closing S-03 and the container's status stream, with fake
/// Managers. Sprint 1 (2 weeks), check day Fri 11 Jan 2030.
@MainActor
final class CoreInteractorWrapUpFlowTests: XCTestCase {
    typealias W = WrapUpFixtures
    typealias F = RolloverFixtures

    private func rig(_ tasks: [ToDoSprint.Task], today: CalendarDay = WrapUpFixtures.checkDay,
                     evaluatedThrough: CalendarDay? = nil, memory: WrapUpCardMemory? = nil) -> DayEvaluationRig {
        let rig = DayEvaluationRig(schedule: W.sprint1(evaluatedThrough: evaluatedThrough ?? today), tasks: tasks, today: today)
        rig.sprints.setCardMemory(memory)
        return rig
    }

    // MARK: closeWrapUpFlow (AC-13, AC-14, AC-45, AC-48)

    func test_SC_AC13_closeAfterSomeChoices_choicesKept_cardCompact() async throws {
        // Given the check day, a full card, and the user carried "Fix bike" in the check;
        // When the user closes the sheet; Then the card memory is compact and "Fix bike" stays carried.
        let rig = rig([W.callBank, W.fixBike], memory: W.memory(compact: false))
        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.fixBike.id, for: F.s1Start)

        await rig.interactor.closeWrapUpFlow(for: F.s1Start)

        XCTAssertEqual(rig.sprints.storedCardMemory, W.memory(compact: true))
        XCTAssertEqual(rig.stored(W.fixBike)?.sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 3))
    }

    func test_SC_AC14_closeUndecided_tasksStillInThisSprint_cardCompact() async {
        // Given the check day with two undecided tasks; When the user closes the sheet without deciding;
        // Then both are still unfinished in sprint 1 (untouched) and the card is compact.
        let rig = rig([W.callBank, W.fixBike], memory: W.memory(compact: false))

        await rig.interactor.closeWrapUpFlow(for: F.s1Start)

        XCTAssertEqual(rig.stored(W.callBank), W.callBank)
        XCTAssertEqual(rig.stored(W.fixBike), W.fixBike)
        XCTAssertEqual(rig.tasks.calls, [])
        XCTAssertEqual(rig.sprints.storedCardMemory, W.memory(compact: true))
    }

    func test_SC_close_cardExistsButNotYetRecorded_setsCompact() async {
        // Given the check day with an unfinished task and no memory yet; When the sheet is closed;
        // Then the card is recorded compact.
        let rig = rig([W.callBank])

        await rig.interactor.closeWrapUpFlow(for: F.s1Start)

        XCTAssertEqual(rig.sprints.storedCardMemory, W.memory(compact: true))
    }

    func test_SC_PL_close_beforeCheckDay_planningFromMoreMenu_writesNothing() async {
        // Given Sat 5 Jan (no card exists) and planning was opened from the More menu;
        // When the sheet is closed; Then no card memory is written.
        let rig = rig([W.callBank], today: W.setBackDay)

        await rig.interactor.closeWrapUpFlow(for: F.s1Start)

        XCTAssertEqual(rig.sprints.cardWriteAttemptCount, 0)
        XCTAssertNil(rig.sprints.storedCardMemory)
    }

    func test_SC_close_sprintEnding_storedScheduleStale_noEvaluation_writesNothing() async {
        // Given the sheet of sprint 1 is open and it is now Sun 13 Jan, not yet evaluated;
        // When the sheet is closed; Then the stored schedule is only read (no evaluation runs) and nothing
        // is written.
        let rig = rig([W.callBank], today: F.s2Start, evaluatedThrough: W.lastDay, memory: W.memory(compact: false))

        await rig.interactor.closeWrapUpFlow(for: F.s1Start)

        XCTAssertEqual(rig.sprints.replaceScheduleCalls, [])
        XCTAssertEqual(rig.sprints.cardWriteAttemptCount, 0)
        XCTAssertEqual(rig.tasks.nonEmptyReplaceBatches, [])
    }

    func test_SC_close_otherSprint_writesNothing() async {
        // Given sprint 1 is current; When a flow for the sprint starting Sun 13 Jan is closed; Then nothing is written.
        let rig = rig([W.callBank], memory: W.memory(compact: false))

        await rig.interactor.closeWrapUpFlow(for: F.s2Start)

        XCTAssertEqual(rig.sprints.cardWriteAttemptCount, 0)
    }

    func test_SC_AC13_close_saveFails_neverThrows_memoryUnchanged() async {
        // Given the card memory cannot be saved; When the sheet is closed; Then the call returns normally
        // (no warning; it cannot throw) and the memory is unchanged.
        let rig = rig([W.callBank], memory: W.memory(compact: false))
        rig.sprints.failSetCardMemory(with: .saveFailed)

        await rig.interactor.closeWrapUpFlow(for: F.s1Start)

        XCTAssertEqual(rig.sprints.storedCardMemory, W.memory(compact: false))
    }

    func test_SC_AC45_AC48_leavingTheCheck_isNotADataChange_heldToastStays() async {
        // Given VoiceOver is running and a "Deleted …" toast of a task deleted in the check is held;
        // When the user leaves the check (closes the sheet); Then the toast stays and undo is still available.
        let rig = rig([W.callBank], memory: W.memory(compact: false))
        let (bar, window) = W.heldUndoBar(for: W.fixBike)
        await rig.bars.show(bar, window: window)

        await rig.interactor.closeWrapUpFlow(for: F.s1Start)

        XCTAssertEqual(rig.bars.storedBars, [bar])
    }

    func test_SC_AC48_afterLeaving_nextDataChange_endsTheToast() async throws {
        // Given the held toast survived leaving the check; When the user then makes a change to data
        // (marks a task done in My Sprint); Then the toast ends.
        let rig = rig([W.callBank], memory: W.memory(compact: false))
        let (bar, window) = W.heldUndoBar(for: W.fixBike)
        await rig.bars.show(bar, window: window)
        await rig.interactor.closeWrapUpFlow(for: F.s1Start)

        try await rig.interactor.markDone(W.callBank.id)

        XCTAssertEqual(rig.bars.storedBars, [])
    }

    // MARK: wrapUpFlowUpdates (APP-FLOW S-03: the sheet closes by itself at sprint end)

    func test_SC_flowStatus_open_thenEndedAtSprintEnd_andFinishes() async {
        // Given the container is open on the last day Sat 12 Jan; When midnight passes and the evaluation
        // makes sprint 2 current; Then the status is `.open` then `.ended`, and the stream finishes.
        let rig = rig([W.callBank], today: W.lastDay)
        let watcher = StreamFinishWatcher(rig.interactor.wrapUpFlowUpdates(for: F.s1Start))
        defer { watcher.cancel() }
        _ = await waitUntil { !watcher.values.isEmpty }
        XCTAssertEqual(watcher.values, [.open])

        rig.day.moveTo(F.s2Start)
        await rig.interactor.evaluateDay()

        let finished = await waitUntil { watcher.finished }
        XCTAssertTrue(finished, "values: \(watcher.values)")
        XCTAssertEqual(watcher.values, [.open, .ended])
    }

    func test_SC_flowStatus_dayChangeWithinTheSprint_staysOpen() async {
        // Given the container is open on the check day; When the day turns to the last day (evaluated);
        // Then it stays `.open` and does not finish.
        let rig = rig([W.callBank])
        let watcher = StreamFinishWatcher(rig.interactor.wrapUpFlowUpdates(for: F.s1Start))
        defer { watcher.cancel() }
        _ = await waitUntil { !watcher.values.isEmpty }

        rig.day.moveTo(W.lastDay)
        await rig.interactor.evaluateDay()
        await settle()

        XCTAssertEqual(watcher.values, [.open])
        XCTAssertFalse(watcher.finished)
    }

    func test_SC_PL_flowStatus_openedFromMoreMenuBeforeCheckDay_staysOpen() async {
        // Given planning was opened from the More menu on Sat 5 Jan (sprint 1 current);
        // When the status is followed; Then it is `.open` (the container closes only when its sprint ends).
        let rig = rig([W.callBank], today: W.setBackDay)
        let watcher = StreamFinishWatcher(rig.interactor.wrapUpFlowUpdates(for: F.s1Start))
        defer { watcher.cancel() }

        _ = await waitUntil { !watcher.values.isEmpty }
        await settle()

        XCTAssertEqual(watcher.values, [.open])
        XCTAssertFalse(watcher.finished)
    }

    func test_SC_flowStatus_sprintAlreadyEnded_endsAndFinishes() async {
        // Given sprint 2 is current; When a container for sprint 1 follows its status;
        // Then the last value is `.ended` and the stream finishes.
        let rig = DayEvaluationRig(schedule: F.inSprint2(evaluatedThrough: F.s2Start), tasks: [], today: F.s2Start)
        let watcher = StreamFinishWatcher(rig.interactor.wrapUpFlowUpdates(for: F.s1Start))
        defer { watcher.cancel() }

        let finished = await waitUntil { watcher.finished }

        XCTAssertTrue(finished)
        XCTAssertEqual(watcher.values.last, .ended)
    }
}
