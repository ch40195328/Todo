import Foundation
import XCTest
@testable import ToDoSprint

/// `PlanningDecisionPolicy` (PL 3.3; AC-7, AC-20, AC-23, AC-45; PL TSD 6.3): skip and accept memory keyed by
/// the planned sprint's start, undo of each, pruning of keys earlier than the current sprint's start.
final class PlanningDecisionPolicyTests: XCTestCase {

    private typealias P = PlanningFixtures

    /// Mon 17 Dec 2029: a sprint start before sprint 1, so a stale key.
    private let staleKey = PlanningFixtures.day(2029, 12, 17)

    // MARK: markSkipped (AC-7)

    func test_PL_AC7_markSkipped_insertsThePlannedSprintKey_changesNothingElse() {
        // Given Tax return with no memory, in no sprint;
        // When it is marked skipped for sprint 2 while sprint 1 is current;
        // Then only `skipped` gains Sun 13 Jan: title, effort, deadline, bucket, status, membership, expiry,
        // offer memory and createdAt are unchanged.
        let result = PlanningDecisionPolicy.markSkipped(P.taxReturn, plannedSprintStart: P.s2Start, currentSprintStart: P.s1Start)

        XCTAssertEqual(result, P.with(P.taxReturn, skipped: [P.s2Start]))
    }

    func test_PL_AC7_markSkipped_keepsKeysOfTheCurrentAndLaterSprints() {
        // Given a task skipped for sprint 1 (current) and accepted for sprint 3;
        // When it is marked skipped for sprint 2;
        // Then skipped = {sprint 1, sprint 2}, accepted = {sprint 3}.
        let task = P.with(P.taxReturn, skipped: [P.s1Start], accepted: [P.s3Start])

        let result = PlanningDecisionPolicy.markSkipped(task, plannedSprintStart: P.s2Start, currentSprintStart: P.s1Start)

        XCTAssertEqual(result.planningMemory, PlanningMemory(skipped: [P.s1Start, P.s2Start], accepted: [P.s3Start]))
    }

    func test_PL_markSkipped_prunesKeysEarlierThanTheCurrentSprint_fromBothSets() {
        // Given a task with stale keys (Mon 17 Dec 2029, before sprint 1) in skipped and accepted;
        // When it is marked skipped for sprint 3 while sprint 2 is current;
        // Then the stale key and sprint 1's key are dropped; sprint 2's key (current) stays.
        let task = P.with(P.taxReturn, skipped: [staleKey, P.s1Start, P.s2Start], accepted: [staleKey, P.s1Start])

        let result = PlanningDecisionPolicy.markSkipped(task, plannedSprintStart: P.s3Start, currentSprintStart: P.s2Start)

        XCTAssertEqual(result.planningMemory, PlanningMemory(skipped: [P.s2Start, P.s3Start], accepted: []))
    }

    // MARK: markAccepted (AC-6)

    func test_PL_AC6_markAccepted_insertsTheKeyInAccepted_only() {
        // Given Tax return already pulled into the next sprint (membership Sun 13 Jan);
        // When it is marked accepted for sprint 2;
        // Then accepted = {Sun 13 Jan}; skipped is empty; the membership is the one it came with.
        let pulled = P.with(P.taxReturn, membership: P.member(P.s2Start))

        let result = PlanningDecisionPolicy.markAccepted(pulled, plannedSprintStart: P.s2Start, currentSprintStart: P.s1Start)

        XCTAssertEqual(result, P.with(pulled, accepted: [P.s2Start]))
    }

    func test_PL_markAccepted_prunesStaleKeys() {
        // Given stale keys from before the current sprint;
        // When marked accepted for sprint 2 while sprint 1 is current;
        // Then only the new key remains.
        let task = P.with(P.taxReturn, skipped: [staleKey], accepted: [staleKey])

        let result = PlanningDecisionPolicy.markAccepted(task, plannedSprintStart: P.s2Start, currentSprintStart: P.s1Start)

        XCTAssertEqual(result.planningMemory, PlanningMemory(skipped: [], accepted: [P.s2Start]))
    }

    // MARK: undoAccept (AC-23)

    func test_PL_AC23_undoAccept_clearsMembershipAndMark_restoresTheTaskBeforeTheAccept() {
        // Given Tax return accepted into sprint 2 (membership Sun 13 Jan, accepted {Sun 13 Jan});
        // When the accept is undone for sprint 2;
        // Then the task equals Tax return before the accept: no membership (carried count 0), no mark.
        let accepted = P.with(P.with(P.taxReturn, accepted: [P.s2Start]), membership: P.member(P.s2Start))

        XCTAssertEqual(PlanningDecisionPolicy.undoAccept(accepted, plannedSprintStart: P.s2Start), P.taxReturn)
    }

    func test_PL_AC23_undoAccept_afterRollover_sameStartDay_stillLeavesTheSprint() {
        // Given Tax return accepted into sprint 2, and sprint 2 has since become the active sprint (same start day);
        // When the accept is undone for sprint 2;
        // Then the membership is cleared (it leaves the sprint it was accepted into).
        let accepted = P.with(P.with(P.taxReturn, accepted: [P.s2Start]), membership: P.member(P.s2Start))

        XCTAssertNil(PlanningDecisionPolicy.undoAccept(accepted, plannedSprintStart: P.s2Start)?.sprintMembership)
    }

    func test_PL_AC23_undoAccept_membershipMovedSince_keepsMembership_clearsOnlyTheMark() {
        // Given a task accepted for sprint 2 that is now in sprint 3 (moved since);
        // When the accept is undone for sprint 2;
        // Then only the mark is removed; the sprint 3 membership stays.
        let moved = P.with(P.with(P.taxReturn, accepted: [P.s2Start]), membership: P.member(P.s3Start))

        let result = PlanningDecisionPolicy.undoAccept(moved, plannedSprintStart: P.s2Start)

        XCTAssertEqual(result, P.with(P.with(P.taxReturn, accepted: []), membership: P.member(P.s3Start)))
    }

    func test_PL_AC23_undoAccept_doneInThatSprint_keepsMembership_clearsOnlyTheMark() {
        // Given a task accepted for sprint 2 in this-sprint planning and since marked done in sprint 2;
        // When the accept is undone;
        // Then the mark is removed and the done task stays in its sprint (PL TSD 14, interpretation 2).
        var done = P.with(P.with(P.taxReturn, accepted: [P.s2Start]), membership: P.member(P.s2Start))
        done.status = .done(on: P.s2Day2)

        let result = PlanningDecisionPolicy.undoAccept(done, plannedSprintStart: P.s2Start)

        var expected = P.with(P.taxReturn, membership: P.member(P.s2Start))
        expected.status = .done(on: P.s2Day2)
        XCTAssertEqual(result, expected)
    }

    func test_PL_AC23_undoAccept_expiredMeanwhile_clearsOnlyTheMark_staysExpired() {
        // Given a task accepted for sprint 2 that expired meanwhile (membership nil, expiredOn set);
        // When the accept is undone;
        // Then only the mark is cleared; expiredOn stays.
        var expired = P.with(P.taxReturn, accepted: [P.s2Start])
        expired.expiredOn = P.wed16Jan

        let result = PlanningDecisionPolicy.undoAccept(expired, plannedSprintStart: P.s2Start)

        var expected = P.taxReturn
        expected.expiredOn = P.wed16Jan
        XCTAssertEqual(result, expected)
    }

    func test_PL_AC23_undoAccept_nothingToUndo_nil() {
        // Given a task with no accepted mark and no membership;
        // When the accept is undone for sprint 2;
        // Then nothing changes (nil).
        XCTAssertNil(PlanningDecisionPolicy.undoAccept(P.taxReturn, plannedSprintStart: P.s2Start))
    }

    func test_PL_AC23_undoAccept_keepsOtherSprintsKeys() {
        // Given a task accepted for sprint 2 with a skip key for sprint 3;
        // When the accept is undone for sprint 2;
        // Then the skip key for sprint 3 stays.
        let task = P.with(P.with(P.taxReturn, skipped: [P.s3Start], accepted: [P.s2Start]), membership: P.member(P.s2Start))

        XCTAssertEqual(PlanningDecisionPolicy.undoAccept(task, plannedSprintStart: P.s2Start)?.planningMemory,
                       PlanningMemory(skipped: [P.s3Start], accepted: []))
    }

    // MARK: undoSkip (AC-45)

    func test_PL_AC45_undoSkip_removesTheKey_restoresTheTaskBeforeTheSkip() {
        // Given Tax return skipped for sprint 2;
        // When the skip is undone for sprint 2;
        // Then the task equals Tax return before the skip.
        XCTAssertEqual(PlanningDecisionPolicy.undoSkip(P.with(P.taxReturn, skipped: [P.s2Start]), plannedSprintStart: P.s2Start), P.taxReturn)
    }

    func test_PL_AC45_undoSkip_keyAbsentOrPruned_nil() {
        // Given a task with no skip key for sprint 2 (never skipped, or pruned), but one for sprint 3;
        // When the skip is undone for sprint 2;
        // Then nothing changes (nil).
        XCTAssertNil(PlanningDecisionPolicy.undoSkip(P.taxReturn, plannedSprintStart: P.s2Start))
        XCTAssertNil(PlanningDecisionPolicy.undoSkip(P.with(P.taxReturn, skipped: [P.s3Start]), plannedSprintStart: P.s2Start))
    }

    func test_PL_AC45_undoSkip_keepsOtherKeys_andMembership() {
        // Given a task skipped for sprints 2 and 3, later pulled into sprint 2 by the picker (AC-20);
        // When the skip for sprint 2 is undone;
        // Then skipped = {sprint 3} and the membership stays.
        let task = P.with(P.with(P.taxReturn, skipped: [P.s2Start, P.s3Start]), membership: P.member(P.s2Start))

        let result = PlanningDecisionPolicy.undoSkip(task, plannedSprintStart: P.s2Start)

        XCTAssertEqual(result, P.with(P.with(P.taxReturn, skipped: [P.s3Start]), membership: P.member(P.s2Start)))
    }

    // MARK: Round trips

    func test_PL_AC7_AC45_skipThenUndo_roundTripsExactly() {
        // Given Renew passport; When skipped for sprint 2 and the skip undone; Then it is exactly as before.
        let skipped = PlanningDecisionPolicy.markSkipped(P.renewPassport, plannedSprintStart: P.s2Start, currentSprintStart: P.s1Start)

        XCTAssertEqual(PlanningDecisionPolicy.undoSkip(skipped, plannedSprintStart: P.s2Start), P.renewPassport)
    }

    func test_PL_AC6_AC23_pullAcceptThenUndo_roundTripsExactly() {
        // Given Renew passport pulled into the next sprint and marked accepted for sprint 2;
        // When the accept is undone; Then it is exactly as before the accept.
        let accepted = PlanningDecisionPolicy.markAccepted(P.with(P.renewPassport, membership: P.member(P.s2Start)),
                                                           plannedSprintStart: P.s2Start, currentSprintStart: P.s1Start)

        XCTAssertEqual(PlanningDecisionPolicy.undoAccept(accepted, plannedSprintStart: P.s2Start), P.renewPassport)
    }
}
