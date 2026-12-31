import Foundation
import XCTest
@testable import ToDoSprint

/// The carried count rules end to end (SC TSD 6.8, 7.5): choices in the check followed by the real day
/// evaluation (rollover, missed sprints, expiry) with fake Managers. Sprint 1 Sun 30 Dec 2029 to Sat 12 Jan,
/// sprint 2 Sun 13 Jan to Sat 26 Jan, sprint 3 from Sun 27 Jan (2 weeks each).
@MainActor
final class CoreInteractorCarriedCountTests: XCTestCase {
    typealias W = WrapUpFixtures
    typealias F = RolloverFixtures

    private func rig(_ tasks: [ToDoSprint.Task]) -> DayEvaluationRig {
        DayEvaluationRig(schedule: W.sprint1(evaluatedThrough: W.checkDay), tasks: tasks, today: W.checkDay)
    }

    /// Moves to `day` and runs the day evaluation, as a launch or midnight does.
    private func pass(to day: CalendarDay, _ rig: DayEvaluationRig) async {
        rig.day.moveTo(day)
        await rig.interactor.evaluateDay()
    }

    func test_SC_AC7_carriedInCheck_nextSprintStarts_inThisSprint_stillCarriedOnce() async throws {
        // Given "Call bank" was carried in the check (count 1, next sprint);
        // When sprint 2 starts (Sun 13 Jan); Then it is in sprint 2's This sprint with count still 1 (no second carry).
        let rig = rig([W.callBank])
        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.callBank.id, for: F.s1Start)

        await pass(to: F.s2Start, rig)

        let stored = try XCTUnwrap(rig.stored(W.callBank))
        XCTAssertEqual(rig.sprints.storedSchedule?.currentSprint, F.sprint2)
        XCTAssertEqual(stored.sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 1))
        XCTAssertEqual(SprintPlacementPolicy.placement(of: stored, currentSprint: F.sprint2), .thisSprint)
    }

    func test_SC_AC49_carriedInCheck_nextSprintPassesUnseen_inCurrentSprint_carriedOnce() async throws {
        // Given "Call bank" was carried in the check (count 1) and sprint 2 passes unseen;
        // When the app opens on Mon 28 Jan (sprint 3); Then it is in sprint 3 with count still 1.
        let rig = rig([W.callBank])
        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.callBank.id, for: F.s1Start)

        await pass(to: W.day(2030, 1, 28), rig)

        XCTAssertEqual(rig.sprints.storedSchedule?.currentSprint, F.sprint3)
        XCTAssertEqual(rig.stored(W.callBank)?.sprintMembership, SprintMembership(sprintStart: F.s3Start, carriedCount: 1))
    }

    func test_SC_AC27_undecidedAtSprintEnd_carriedAutomatically_plusOne_noneDoneOrDeleted() async {
        // Given "Call bank" (count 0) and "Fix bike" (count 2) were left undecided;
        // When sprint 2 starts; Then both are in sprint 2, counts 1 and 3, still open, and no task was deleted.
        let rig = rig([W.callBank, W.fixBike, W.bookDentist])

        await pass(to: F.s2Start, rig)

        XCTAssertEqual(rig.stored(W.callBank)?.sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 1))
        XCTAssertEqual(rig.stored(W.fixBike)?.sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 3))
        XCTAssertEqual(rig.stored(W.callBank)?.status, .open)
        XCTAssertEqual(rig.stored(W.fixBike)?.status, .open)
        XCTAssertEqual(rig.tasks.storedTasks.count, 3)
        XCTAssertFalse(rig.tasks.calls.contains { if case .delete = $0 { return true } else { return false } })
    }

    func test_SC_AC35_missedSprints_undecidedCarriedOnce_nextSectionNoNewCarry() async {
        // Given at the end of sprint 1 "Call bank" was undecided (count 0) and "Water plants" sat in the Next
        // sprint section (count 1), and sprint 2 passes unseen;
        // When the app opens on Mon 28 Jan (sprint 3); Then "Call bank" is in sprint 3 carried once,
        // and "Water plants" is in sprint 3 with count still 1.
        let rig = rig([W.callBank, W.waterPlants])

        await pass(to: W.day(2030, 1, 28), rig)

        XCTAssertEqual(rig.stored(W.callBank)?.sprintMembership, SprintMembership(sprintStart: F.s3Start, carriedCount: 1))
        XCTAssertEqual(rig.stored(W.waterPlants)?.sprintMembership, SprintMembership(sprintStart: F.s3Start, carriedCount: 1))
    }

    func test_SC_AC9_sentBackInCheck_thenRollover_staysOutOfSprints_countZero() async throws {
        // Given "Fix bike" (count 2) was sent back in the check; When sprint 2 starts;
        // Then it is still in no sprint (not carried).
        let rig = rig([W.fixBike])
        try await rig.interactor.applyChoice(.sendBackToBucket, to: W.fixBike.id, for: F.s1Start)

        await pass(to: F.s2Start, rig)

        XCTAssertNil(rig.stored(W.fixBike)?.sprintMembership)
        XCTAssertEqual(rig.stored(W.fixBike)?.status, .open)
    }

    func test_SC_AC5_doneInCheck_thenRollover_notCarried_staysDone() async throws {
        // Given "Call bank" was marked done in the check; When sprint 2 starts;
        // Then it stays done in sprint 1 (completed, not carried).
        let rig = rig([W.callBank])
        try await rig.interactor.applyChoice(.done, to: W.callBank.id, for: F.s1Start)

        await pass(to: F.s2Start, rig)

        let stored = rig.stored(W.callBank)
        XCTAssertEqual(stored?.status, .done(on: W.checkDay))
        XCTAssertEqual(stored?.sprintMembership, F.membership(F.s1Start))
        XCTAssertEqual(stored.map { SprintPlacementPolicy.placement(of: $0, currentSprint: F.sprint2) }, .completed)
    }

    func test_SC_AC12_mixedChoices_thenRollover_eachOutcomeKept_undecidedCarried() async throws {
        // Given four tasks: one done, one carried, one sent back and one left undecided in the check;
        // When sprint 2 starts; Then done stays done, carried is in sprint 2 with count 1, sent back stays
        // out, and the undecided one is carried with count 1.
        let leftOpen = F.task(9, title: "Plan offsite", membership: F.membership(F.s1Start))
        let rig = rig([W.callBank, W.renewPassport, W.fixBike, leftOpen])
        try await rig.interactor.applyChoice(.done, to: W.callBank.id, for: F.s1Start)
        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.renewPassport.id, for: F.s1Start)
        try await rig.interactor.applyChoice(.sendBackToBucket, to: W.fixBike.id, for: F.s1Start)

        await pass(to: F.s2Start, rig)

        XCTAssertEqual(rig.stored(W.callBank)?.status, .done(on: W.checkDay))
        XCTAssertEqual(rig.stored(W.renewPassport)?.sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 1))
        XCTAssertNil(rig.stored(W.fixBike)?.sprintMembership)
        XCTAssertEqual(rig.stored(leftOpen)?.sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 1))
    }

    func test_SC_AC50_carriedTwiceExpires_countZero_extendedAndAdded_noCarriedMark() async throws {
        // Given "File taxes" is in sprint 1 with count 2, Firm due Sat 12 Jan;
        // When Sun 13 Jan is evaluated it moves to Expired with no membership (count reset);
        // When it is extended and added to the sprint again; Then its count starts at 0.
        let fileTaxes = F.task(9, title: "File taxes", deadline: .firm(W.lastDay), membership: F.membership(F.s1Start, carried: 2))
        let rig = rig([fileTaxes])

        await pass(to: F.s2Start, rig)
        XCTAssertEqual(rig.stored(fileTaxes)?.expiredOn, W.lastDay)
        XCTAssertNil(rig.stored(fileTaxes)?.sprintMembership)

        try await rig.interactor.extend(fileTaxes.id, with: .dated(.firm, .plusOneWeek))
        try await rig.interactor.addToSprint(fileTaxes.id, slot: .thisSprint)

        XCTAssertEqual(rig.stored(fileTaxes)?.sprintMembership, SprintMembership(sprintStart: F.s2Start, carriedCount: 0))
    }
}
