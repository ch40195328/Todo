import Foundation
import XCTest
@testable import ToDoSprint

/// `ensureDayEvaluated()` and `currentSchedule()` before user commands (SP TSD 5.4, 5.5): an action in the
/// second after midnight lands in the new sprint and is not marked carried; a failed evaluation fails the
/// action with `PersistenceError` and sets no issue. Also the undo restore after a rollover (SP TSD 5.5).
/// Stored: sprint 1 evaluated through Sat 12 Jan; today Sun 13 Jan (the evaluation has not run yet).
@MainActor
final class CoreInteractorDayEvaluationCommandsTests: XCTestCase {
    private typealias F = RolloverFixtures
    private typealias T = DayEvaluationTasks

    private func justAfterMidnight(_ tasks: [ToDoSprint.Task]) -> DayEvaluationRig {
        DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: F.s1Last), tasks: tasks, today: F.s2Start)
    }

    // MARK: currentSchedule / ensureDayEvaluated

    func test_SP_AC10_currentSchedule_staleSchedule_evaluatesFirst_returnsNewSprint() async throws {
        // Given the stored schedule was last evaluated on Sat 12 Jan; When currentSchedule() is read on Sun 13 Jan;
        // Then it is sprint 2, and that is what is stored.
        let rig = justAfterMidnight([])

        let schedule = try await rig.interactor.currentSchedule()

        XCTAssertEqual(schedule, F.inSprint2(evaluatedThrough: F.s2Start))
        XCTAssertEqual(rig.sprints.storedSchedule, F.inSprint2(evaluatedThrough: F.s2Start))
    }

    func test_SP_AC11_currentSchedule_noSchedule_throwsNoActiveSprint() async {
        // Given no schedule (before onboarding); When currentSchedule() is read; Then TaskActionError.noActiveSprint.
        let rig = DayEvaluationRig(schedule: nil, today: F.s2Start)
        do {
            _ = try await rig.interactor.currentSchedule()
            XCTFail("expected noActiveSprint")
        } catch {
            XCTAssertEqual(error as? TaskActionError, .noActiveSprint)
        }
    }

    func test_SP_AC10_ensureDayEvaluated_alreadyEvaluatedToday_writesNothing() async throws {
        // Given the schedule is evaluated through today; When ensureDayEvaluated() runs;
        // Then no schedule write and no task write happen.
        let rig = DayEvaluationRig(schedule: F.inSprint2(evaluatedThrough: F.s2Start), tasks: [T.callBank], today: F.s2Start)

        try await rig.interactor.ensureDayEvaluated()

        XCTAssertEqual(rig.sprints.replaceScheduleCalls, [])
        XCTAssertEqual(rig.tasks.nonEmptyReplaceBatches, [])
    }

    func test_SP_AC41_ensureDayEvaluated_failure_rethrowsPersistenceError_noIssue() async {
        // Given a stale schedule with an expiry pending and a failing task write;
        // When ensureDayEvaluated() runs; Then it throws PersistenceError.saveFailed and the issue is not set
        // (the action's own alert shows; never two alerts for one failure).
        let rig = justAfterMidnight([T.fileTaxes])
        rig.tasks.failReplace(with: .saveFailed)
        do {
            try await rig.interactor.ensureDayEvaluated()
            XCTFail("expected a failure")
        } catch {
            XCTAssertEqual(error as? PersistenceError, .saveFailed)
        }
        XCTAssertFalse(rig.day.everSetAnIssue, "calls: \(rig.day.evaluationIssueCalls)")
    }

    // MARK: Commands just after midnight (AC-10, AC-40)

    func test_SP_AC10_addToThisSprint_justAfterMidnight_landsInNewSprint_notCarried() async throws {
        // Given "Water plants" in no sprint and the evaluation not yet run on Sun 13 Jan;
        // When the user adds it to this sprint; Then it is in sprint 2 (Sun 13 Jan) with count 0,
        // and the schedule is sprint 2.
        let rig = justAfterMidnight([T.waterPlants])

        try await rig.interactor.addToSprint(T.waterPlants.id, slot: .thisSprint)

        XCTAssertEqual(rig.stored(T.waterPlants)?.sprintMembership, F.membership(F.s2Start, carried: 0))
        XCTAssertEqual(rig.sprints.storedSchedule?.currentSprint, F.sprint2)
    }

    func test_SP_AC33_addToNextSprint_justAfterMidnight_landsInNewNextSprint() async throws {
        // Given the same; When the user adds it to the next sprint; Then its membership is Sun 27 Jan (sprint 3).
        let rig = justAfterMidnight([T.waterPlants])

        try await rig.interactor.addToSprint(T.waterPlants.id, slot: .nextSprint)

        XCTAssertEqual(rig.stored(T.waterPlants)?.sprintMembership, F.membership(F.s3Start, carried: 0))
    }

    func test_SP_AC10_pickerAddSeveral_justAfterMidnight_landsInNewSprint() async throws {
        // Given two tasks in no sprint and the evaluation not yet run; When both are added from the picker;
        // Then both are in sprint 2 with count 0.
        let other = F.task(9, title: "Buy stamps")
        let rig = justAfterMidnight([T.waterPlants, other])

        try await rig.interactor.addToSprint([T.waterPlants.id, other.id], slot: .thisSprint)

        XCTAssertEqual(rig.stored(T.waterPlants)?.sprintMembership, F.membership(F.s2Start, carried: 0))
        XCTAssertEqual(rig.stored(other)?.sprintMembership, F.membership(F.s2Start, carried: 0))
    }

    func test_SP_AC40_markDone_justAfterMidnight_carriedFirst_thenDoneInNewSprint_noToast() async throws {
        // Given "Call bank" open in sprint 1 and the evaluation not yet run on Sun 13 Jan;
        // When the user marks it done; Then it is first carried into sprint 2 (count 1) and then done on Sun 13 Jan,
        // so it sits in sprint 2's Done section; no "Marked done" toast (it was in the active sprint).
        let rig = justAfterMidnight([T.callBank])

        try await rig.interactor.markDone(T.callBank.id)

        var expected = F.with(T.callBank, membership: F.membership(F.s2Start, carried: 1))
        expected.status = .done(on: F.s2Start)
        XCTAssertEqual(rig.stored(T.callBank), expected)
        XCTAssertEqual(rig.bars.storedBars, [])
    }

    func test_SP_AC49_sendBack_justAfterMidnight_carriedTaskLeavesSprint_countZero() async throws {
        // Given "Fix bike" (carried twice) in sprint 1 and the evaluation not yet run;
        // When the user sends it back to its bucket; Then it is in no sprint with no count (not "not in sprint").
        let rig = justAfterMidnight([T.fixBike])

        try await rig.interactor.sendBackToBucket(T.fixBike.id)

        XCTAssertEqual(rig.stored(T.fixBike), F.with(T.fixBike, membership: nil))
    }

    func test_SP_AC49_carriedTwice_sendBack_thenAdd_countStartsAtZero() async throws {
        // Given "Fix bike" carried twice in sprint 2 (evaluated today);
        // When the user sends it back and later adds it to this sprint;
        // Then it is in sprint 2 with count 0 (not marked carried).
        let carriedTwice = F.with(T.fixBike, membership: F.membership(F.s2Start, carried: 2))
        let rig = DayEvaluationRig(schedule: F.inSprint2(evaluatedThrough: F.s2Start), tasks: [carriedTwice], today: F.s2Start)

        try await rig.interactor.sendBackToBucket(carriedTwice.id)
        try await rig.interactor.addToSprint(carriedTwice.id, slot: .thisSprint)

        XCTAssertEqual(rig.stored(carriedTwice)?.sprintMembership, F.membership(F.s2Start, carried: 0))
    }

    func test_SP_AC32_markNotDone_justAfterMidnight_doneOfEndedSprint_notAllowed() async {
        // Given "Book dentist" done in sprint 1 and the evaluation not yet run on Sun 13 Jan;
        // When the user taps its checkmark (mark not done); Then it is rejected (it is no longer in Done),
        // and the task is unchanged.
        let rig = justAfterMidnight([T.bookDentist])
        do {
            try await rig.interactor.markNotDone(T.bookDentist.id)
            XCTFail("expected markNotDoneNotAllowed")
        } catch {
            XCTAssertEqual(error as? TaskActionError, .markNotDoneNotAllowed)
        }
        XCTAssertEqual(rig.stored(T.bookDentist), T.bookDentist)
        XCTAssertEqual(rig.sprints.storedSchedule?.currentSprint, F.sprint2)
    }

    func test_SP_AC10_placeInActiveSprint_justAfterMidnight_newSprintStart_countZero() async throws {
        // Given the evaluation not yet run on Sun 13 Jan; When a task created from My Sprint is placed;
        // Then its membership is Sun 13 Jan with count 0.
        let rig = justAfterMidnight([])

        let placed = try await rig.interactor.placeInActiveSprint(T.waterPlants)

        XCTAssertEqual(placed.sprintMembership, F.membership(F.s2Start, carried: 0))
    }

    func test_SP_AC10_command_evaluationFails_actionThrows_nothingWritten() async {
        // Given the evaluation not yet run on Sun 13 Jan and a failing schedule write;
        // When the user adds "Water plants" to this sprint;
        // Then the action throws PersistenceError.saveFailed, the task is unchanged and no issue is set.
        let rig = justAfterMidnight([T.waterPlants])
        rig.sprints.failReplaceSchedule(with: .saveFailed)
        do {
            try await rig.interactor.addToSprint(T.waterPlants.id, slot: .thisSprint)
            XCTFail("expected a failure")
        } catch {
            XCTAssertEqual(error as? PersistenceError, .saveFailed)
        }
        XCTAssertEqual(rig.stored(T.waterPlants), T.waterPlants)
        XCTAssertFalse(rig.day.everSetAnIssue)
    }

    // MARK: Undo after a rollover (SP TSD 5.5, BT 5.4.1)

    func test_SP_AC40_undoDelete_afterRollover_restoredTaskCarried() async throws {
        // Given "Call bank" in sprint 1 deleted on Sat 12 Jan (its undo toast is held: VoiceOver running);
        // When midnight passes, the evaluation runs, and the user taps Undo;
        // Then the task is back and carried into sprint 2 (count 1), otherwise exactly its snapshot.
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: F.s1Last), tasks: [T.callBank], today: F.s1Last)
        rig.bars.setAssistiveTechnologyRunning(true)
        try await rig.interactor.deleteTask(T.callBank.id)
        guard let bar = rig.bars.storedBars.first else { return XCTFail("no undo toast") }

        rig.day.moveTo(F.s2Start)
        await rig.interactor.evaluateDay()
        try await rig.interactor.undo(bar.id)

        XCTAssertEqual(rig.stored(T.callBank), F.with(T.callBank, membership: F.membership(F.s2Start, carried: 1)))
    }

    func test_SP_AC57_undoDelete_afterRollover_nextSectionTask_movedInNotCarried() async throws {
        // Given "Renew passport" in sprint 1's Next sprint section deleted on Sat 12 Jan; When sprint 3 is reached
        // (sprint 2 passed) and the user taps Undo; Then it is back in sprint 3 with count 0.
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: F.s1Last), tasks: [T.renewPassport], today: F.s1Last)
        rig.bars.setAssistiveTechnologyRunning(true)
        try await rig.interactor.deleteTask(T.renewPassport.id)
        guard let bar = rig.bars.storedBars.first else { return XCTFail("no undo toast") }

        rig.day.moveTo(F.day(2030, 2, 3))
        await rig.interactor.evaluateDay()
        try await rig.interactor.undo(bar.id)

        XCTAssertEqual(rig.stored(T.renewPassport), F.with(T.renewPassport, membership: F.membership(F.s3Start, carried: 0)))
    }
}
