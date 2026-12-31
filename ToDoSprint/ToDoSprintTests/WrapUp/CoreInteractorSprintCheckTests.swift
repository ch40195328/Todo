import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+SprintCheck `applyChoice(_:to:for:)` (SC TSD 6.2, 6.5, 10) with fake Managers.
/// Sprint 1 is 2 weeks (Sun 30 Dec 2029 to Sat 12 Jan 2030), check day Fri 11 Jan; the next sprint starts Sun 13 Jan.
@MainActor
final class CoreInteractorSprintCheckTests: XCTestCase {
    typealias W = WrapUpFixtures
    typealias F = RolloverFixtures

    private func rig(_ tasks: [ToDoSprint.Task], today: CalendarDay = WrapUpFixtures.checkDay,
                     evaluatedThrough: CalendarDay? = nil) -> DayEvaluationRig {
        DayEvaluationRig(schedule: W.sprint1(evaluatedThrough: evaluatedThrough ?? today), tasks: tasks, today: today)
    }

    // MARK: Done (AC-5)

    func test_SC_AC5_done_markedDoneToday_membershipKept_landsInDoneSection() async throws {
        // Given "Call bank" is unfinished in sprint 1 on the check day;
        // When the user chooses Done; Then it is done on Fri 11 Jan, keeps its sprint 1 membership (so it is
        // in the Done section of My Sprint) and is no longer undecided.
        let rig = rig([W.callBank, W.fixBike])

        try await rig.interactor.applyChoice(.done, to: W.callBank.id, for: F.s1Start)

        let stored = try XCTUnwrap(rig.stored(W.callBank))
        XCTAssertEqual(stored.status, .done(on: W.checkDay))
        XCTAssertEqual(stored.sprintMembership, F.membership(F.s1Start))
        XCTAssertEqual(SprintPlacementPolicy.placement(of: stored, currentSprint: F.sprint1), .doneInThisSprint)
        XCTAssertFalse(SprintCheckPolicy.isUndecided(stored, placement: .doneInThisSprint))
    }

    // MARK: Carry (AC-6, AC-8, AC-19, AC-29)

    func test_SC_AC6_AC8_carry_inNextSprintSection_carriedOnce_sameBucket_notInActiveSprint() async throws {
        // Given "Call bank" (never carried, Work) is unfinished on the check day;
        // When the user carries it; Then it is in the next sprint (Sun 13 Jan) with carried count 1, open,
        // in the Next sprint section (not the active sprint), still in Work.
        let rig = rig([W.callBank])

        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.callBank.id, for: F.s1Start)

        let stored = try XCTUnwrap(rig.stored(W.callBank))
        XCTAssertEqual(stored.sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 1))
        XCTAssertEqual(stored.status, .open)
        XCTAssertEqual(stored.bucketID, F.work.id)
        XCTAssertEqual(SprintPlacementPolicy.placement(of: stored, currentSprint: F.sprint1), .nextSprint)
    }

    func test_SC_AC29_carry_carriedTwice_countThree() async throws {
        // Given "Fix bike" was carried twice; When it is carried in the check; Then its count is 3.
        let rig = rig([W.fixBike])

        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.fixBike.id, for: F.s1Start)

        XCTAssertEqual(rig.stored(W.fixBike)?.sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 3))
    }

    func test_SC_AC19_carry_attributesUnchanged_onlyMembershipChanges() async throws {
        // Given "Renew passport" (3h, Soft due Fri 1 Mar, Work); When carried;
        // Then the stored task equals the original except its membership.
        let rig = rig([W.renewPassport])

        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.renewPassport.id, for: F.s1Start)

        var expected = W.renewPassport
        expected.sprintMembership = SprintMembership(sprintStart: F.s2Start, carriedCount: 1)
        XCTAssertEqual(rig.stored(W.renewPassport), expected)
    }

    // MARK: Send back (AC-9, AC-19, AC-40)

    func test_SC_AC9_AC19_sendBack_outOfSprint_notDone_inBucket_attributesUnchanged() async throws {
        // Given "Renew passport" is unfinished in sprint 1; When the user sends it back to its bucket;
        // Then it is in no sprint, still open, in Work, and everything else is unchanged.
        let rig = rig([W.renewPassport])

        try await rig.interactor.applyChoice(.sendBackToBucket, to: W.renewPassport.id, for: F.s1Start)

        var expected = W.renewPassport
        expected.sprintMembership = nil
        XCTAssertEqual(rig.stored(W.renewPassport), expected)
        XCTAssertEqual(SprintPlacementPolicy.placement(of: expected, currentSprint: F.sprint1), .none)
    }

    func test_SC_AC40_carriedTwice_sendBack_thenAddedAgain_countZero() async throws {
        // Given "Fix bike" was carried two times; When it is sent back in the check and later added to the
        // sprint again; Then its count starts at zero (no carried mark).
        let rig = rig([W.fixBike])

        try await rig.interactor.applyChoice(.sendBackToBucket, to: W.fixBike.id, for: F.s1Start)
        XCTAssertNil(rig.stored(W.fixBike)?.sprintMembership)
        try await rig.interactor.addToSprint(W.fixBike.id, slot: .thisSprint)

        XCTAssertEqual(rig.stored(W.fixBike)?.sprintMembership, SprintMembership(sprintStart: F.s1Start, carriedCount: 0))
    }

    // MARK: One task, one write, no toast (AC-10, AC-36, AC-12)

    func test_SC_AC10_AC36_eachChoice_writesOnlyThatTask_once_noToast() async throws {
        // Given five tasks of every kind; When each choice is applied to "Call bank" (fresh data each time);
        // Then exactly one update for "Call bank", every other task unchanged, and no undo toast or other bar.
        let others = [W.fixBike, W.renewPassport, W.bookDentist, W.waterPlants, W.payRent]
        for choice in SprintCheckChoice.allCases {
            let rig = rig([W.callBank] + others)

            try await rig.interactor.applyChoice(choice, to: W.callBank.id, for: F.s1Start)

            XCTAssertEqual(rig.tasks.calls, [.update(W.callBank.id)], "\(choice)")
            for other in others {
                XCTAssertEqual(rig.stored(other), other, "\(choice): \(other.title) changed")
            }
            XCTAssertEqual(rig.bars.storedBars, [], "\(choice): a bar was shown")
        }
    }

    func test_SC_AC12_threeTasks_threeDifferentChoices_allApplied() async throws {
        // Given three unfinished tasks; When the user marks one done, carries one and sends one back;
        // Then each has its own outcome.
        let rig = rig([W.callBank, W.fixBike, W.renewPassport])

        try await rig.interactor.applyChoice(.done, to: W.callBank.id, for: F.s1Start)
        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.fixBike.id, for: F.s1Start)
        try await rig.interactor.applyChoice(.sendBackToBucket, to: W.renewPassport.id, for: F.s1Start)

        XCTAssertEqual(rig.stored(W.callBank)?.status, .done(on: W.checkDay))
        XCTAssertEqual(rig.stored(W.fixBike)?.sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 3))
        XCTAssertNil(rig.stored(W.renewPassport)?.sprintMembership)
        XCTAssertEqual(rig.tasks.calls.count, 3)
    }

    func test_SC_AC12_sameTaskTwice_secondChoiceRejected_oneWrite() async throws {
        // Given "Call bank" was just carried (a double tap); When a second choice arrives for it;
        // Then it fails with noLongerUndecided and nothing more is written.
        let rig = rig([W.callBank])
        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.callBank.id, for: F.s1Start)

        await assertThrowsWrapUp(SprintCheckError.noLongerUndecided) {
            try await rig.interactor.applyChoice(.done, to: W.callBank.id, for: F.s1Start)
        }

        XCTAssertEqual(rig.tasks.calls, [.update(W.callBank.id)])
        XCTAssertEqual(rig.stored(W.callBank)?.sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 1))
    }

    // MARK: Data-change rule (AC-48)

    func test_SC_AC48_choice_isADataChange_endsAHeldToast() async throws {
        // Given VoiceOver is running and a "Deleted …" toast is held until the next data change;
        // When the user makes a choice in the check; Then the toast ends.
        let rig = rig([W.callBank, W.fixBike])
        let (bar, window) = W.heldUndoBar(for: W.payRent)
        await rig.bars.show(bar, window: window)

        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.callBank.id, for: F.s1Start)

        XCTAssertEqual(rig.bars.storedBars, [])
    }

    // MARK: Save errors (AC-23)

    func test_SC_AC23_failedSave_throwsSaveFailed_taskUnchanged_heldToastStays() async {
        // Given the task store fails to save and a held toast is shown; When the user carries "Call bank";
        // Then saveFailed is thrown, the task is unchanged, and the toast stays (no data change happened).
        let rig = rig([W.callBank])
        let (bar, window) = W.heldUndoBar(for: W.payRent)
        await rig.bars.show(bar, window: window)
        rig.tasks.failUpdate(with: .saveFailed)

        await assertThrowsWrapUp(PersistenceError.saveFailed) {
            try await rig.interactor.applyChoice(.carryToNextSprint, to: W.callBank.id, for: F.s1Start)
        }

        XCTAssertEqual(rig.stored(W.callBank), W.callBank)
        XCTAssertEqual(rig.bars.storedBars, [bar])
    }

    func test_SC_AC23_failedSave_earlierChoicesKept_retrySucceeds() async throws {
        // Given "Fix bike" was carried; When the next choice ("Call bank" done) fails to save and is then retried;
        // Then "Fix bike" stays carried, and the retry marks "Call bank" done.
        let rig = rig([W.callBank, W.fixBike])
        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.fixBike.id, for: F.s1Start)
        rig.tasks.failUpdate(with: .saveFailed)

        await assertThrowsWrapUp(PersistenceError.saveFailed) {
            try await rig.interactor.applyChoice(.done, to: W.callBank.id, for: F.s1Start)
        }
        XCTAssertEqual(rig.stored(W.fixBike)?.sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 3))
        XCTAssertEqual(rig.stored(W.callBank), W.callBank)

        rig.tasks.failUpdate(with: nil)
        try await rig.interactor.applyChoice(.done, to: W.callBank.id, for: F.s1Start)
        XCTAssertEqual(rig.stored(W.callBank)?.status, .done(on: W.checkDay))
    }

    // MARK: Guards (AC-2, AC-35)

    func test_SC_AC2_beforeCheckDay_checkNotAvailable_nothingWritten() async {
        // Given today is Thu 10 Jan, the day before the check day; When a choice is attempted;
        // Then checkNotAvailable and no write (no way to start the check early).
        let rig = rig([W.callBank], today: W.dayBeforeCheck)

        for choice in SprintCheckChoice.allCases {
            await assertThrowsWrapUp(SprintCheckError.checkNotAvailable) {
                try await rig.interactor.applyChoice(choice, to: W.callBank.id, for: F.s1Start)
            }
        }

        XCTAssertEqual(rig.tasks.calls, [])
    }

    func test_SC_AC2_otherSprintStart_checkNotAvailable_nothingWritten() async {
        // Given sprint 1 is current on its check day; When a choice names the sprint starting Sun 13 Jan;
        // Then checkNotAvailable and no write.
        let rig = rig([W.callBank])

        await assertThrowsWrapUp(SprintCheckError.checkNotAvailable) {
            try await rig.interactor.applyChoice(.done, to: W.callBank.id, for: F.s2Start)
        }

        XCTAssertEqual(rig.tasks.calls, [])
    }

    func test_SC_AC35_choiceAfterSprintEnded_evaluatesDayFirst_isRejected_choiceNotWritten() async {
        // Given the check was open on the last day (Sat 12 Jan) and it is now Sun 13 Jan, not yet evaluated;
        // When the user taps Done for "Call bank" for sprint 1;
        // Then the day evaluation runs first (sprint 2 is current, "Call bank" was carried by the rollover),
        // the choice is rejected with checkNotAvailable (SC TSD 6.5 step 2) and no choice is written:
        // "Call bank" is not done.
        let rig = rig([W.callBank], today: F.s2Start, evaluatedThrough: W.lastDay)

        await assertThrowsWrapUp(SprintCheckError.checkNotAvailable) {
            try await rig.interactor.applyChoice(.done, to: W.callBank.id, for: F.s1Start)
        }

        XCTAssertEqual(rig.sprints.storedSchedule?.currentSprint, F.sprint2, "the evaluation did not run first")
        XCTAssertFalse(rig.tasks.calls.contains(.update(W.callBank.id)), "the choice was written: \(rig.tasks.calls)")
        XCTAssertEqual(rig.stored(W.callBank)?.status, .open)
        XCTAssertEqual(rig.stored(W.callBank)?.sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 1))
    }

    func test_SC_AC1_staleEvaluationInSameSprint_evaluatesFirst_thenApplies() async throws {
        // Given the schedule was last evaluated on Thu 10 Jan and today is the check day Fri 11 Jan;
        // When the user carries "Call bank"; Then the evaluation runs first (evaluated through Fri 11 Jan)
        // and the choice is applied.
        let rig = rig([W.callBank], today: W.checkDay, evaluatedThrough: W.dayBeforeCheck)

        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.callBank.id, for: F.s1Start)

        XCTAssertEqual(rig.sprints.storedSchedule?.evaluatedThrough, W.checkDay)
        XCTAssertEqual(rig.stored(W.callBank)?.sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 1))
    }

    func test_SC_AC23_evaluationFails_choiceFailsWithPersistenceError_nothingWritten() async {
        // Given the evaluation is due and the schedule write fails; When a choice is made;
        // Then the choice fails with saveFailed (shown as O-5), and the task is not written.
        let rig = rig([W.callBank], today: W.checkDay, evaluatedThrough: W.dayBeforeCheck)
        rig.sprints.failReplaceSchedule(with: .saveFailed)

        await assertThrowsWrapUp(PersistenceError.saveFailed) {
            try await rig.interactor.applyChoice(.done, to: W.callBank.id, for: F.s1Start)
        }

        XCTAssertEqual(rig.stored(W.callBank), W.callBank)
        XCTAssertFalse(rig.tasks.calls.contains(.update(W.callBank.id)))
    }

    func test_SC_noLongerUndecided_done_nextSprint_noSprint_expired_nothingWritten() async {
        // Given a done task, a Next sprint task, a task in no sprint and an expired task;
        // When any choice is attempted on them; Then noLongerUndecided and nothing is written.
        let rig = rig([W.bookDentist, W.waterPlants, W.payRent, W.submitExpenses])

        for task in [W.bookDentist, W.waterPlants, W.payRent, W.submitExpenses] {
            for choice in SprintCheckChoice.allCases {
                await assertThrowsWrapUp(SprintCheckError.noLongerUndecided) {
                    try await rig.interactor.applyChoice(choice, to: task.id, for: F.s1Start)
                }
            }
        }

        XCTAssertEqual(rig.tasks.calls, [])
    }

    func test_SC_AC17_deletedTask_taskNotFound_nothingWritten() async {
        // Given "Call bank" was deleted while the check was open; When a choice for it arrives;
        // Then taskNotFound and nothing is written.
        let rig = rig([W.fixBike])

        await assertThrowsWrapUp(TaskActionError.taskNotFound) {
            try await rig.interactor.applyChoice(.done, to: W.callBank.id, for: F.s1Start)
        }

        XCTAssertEqual(rig.tasks.calls, [])
    }

    // MARK: After a carry (AC-30, AC-47)

    func test_SC_AC47_carried_cannotBeMarkedDone_untilNextSprintStarts() async throws {
        // Given "Call bank" was carried into the next sprint; When the user tries to mark it done;
        // Then it is rejected and it stays open in the next sprint.
        let rig = rig([W.callBank])
        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.callBank.id, for: F.s1Start)

        await assertThrowsWrapUp(TaskActionError.markDoneNotAllowedInNextSprint) {
            try await rig.interactor.markDone(W.callBank.id)
        }

        XCTAssertEqual(rig.stored(W.callBank)?.status, .open)
    }

    func test_SC_AC30_carried_sendBackFromNextSprintSection_leavesSprint_staysInBucket() async throws {
        // Given "Fix bike" was carried; When the user sends it back from the Next sprint section;
        // Then it is in no sprint (count reset), still open in Home.
        let rig = rig([W.fixBike])
        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.fixBike.id, for: F.s1Start)

        try await rig.interactor.sendBackToBucket(W.fixBike.id)

        var expected = W.fixBike
        expected.sprintMembership = nil
        XCTAssertEqual(rig.stored(W.fixBike), expected)
    }
}
