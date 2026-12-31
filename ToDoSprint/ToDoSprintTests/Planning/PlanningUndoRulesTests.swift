import Foundation
import XCTest
@testable import ToDoSprint

/// The planning cases of the shared undo rules (Track B ownership, iteration 4 scope): `UndoGuardPolicy`
/// lets both suggestion payloads restore (the PL helper handles a missing task, BT TSD 6.12);
/// `UndoInvalidationPolicy` ends "Added to …" and "Skipped …" toasts whose task was deleted with a bucket
/// (BT TSD 6.11; DECISIONS "FSD changes from the UX specs and TSDs"); `TransientBarsDisplayMapper` names
/// which toast is shown ("Added to next sprint" / "Added to this sprint" / "Skipped “…”", PL AC-7, AC-23).
final class PlanningUndoRulesTests: XCTestCase {

    private typealias P = PlanningFixtures

    private func bar(_ number: Int, _ kind: TransientBar.Kind) -> TransientBar {
        TransientBar(id: TransientBarID(rawValue: TasksFixtures.uuid(9000 + number)), kind: kind)
    }

    private var accepted: UndoPayload {
        .acceptedSuggestion(taskID: P.taxReturn.id, title: "Tax return", plannedSprintStart: P.s2Start, slot: .nextSprint)
    }

    private var skipped: UndoPayload {
        .skippedSuggestion(taskID: P.renewPassport.id, title: "Renew passport", plannedSprintStart: P.s2Start)
    }

    // MARK: UndoGuardPolicy

    func test_PL_AC23_AC45_undoGuard_suggestionPayloads_canAlwaysRestore() {
        // Given an Add and a Skip toast; When checked against the current buckets, and against no buckets;
        // Then both can restore (the planning helper handles a missing task).
        XCTAssertTrue(UndoGuardPolicy.canRestore(accepted, buckets: P.allBuckets))
        XCTAssertTrue(UndoGuardPolicy.canRestore(skipped, buckets: P.allBuckets))
        XCTAssertTrue(UndoGuardPolicy.canRestore(accepted, buckets: []))
        XCTAssertTrue(UndoGuardPolicy.canRestore(skipped, buckets: []))
    }

    // MARK: UndoInvalidationPolicy (BT AC-51)

    func test_PL_bucketDeletion_endsAddedAndSkippedToasts_ofDeletedTasks_only() {
        // Given toasts: Added (Tax return, Work), Skipped (Renew passport, Home), Added (Pay rent, Home);
        // When the Home bucket is deleted with Renew passport and Pay rent;
        // Then the Skipped toast and the Home Added toast end; the Work Added toast stays.
        let payRent = P.task(409, title: "Pay rent", deadline: .firm(P.s2Last), bucket: P.home)
        let bars = [
            bar(1, .undo(accepted)),
            bar(2, .undo(skipped)),
            bar(3, .undo(.acceptedSuggestion(taskID: payRent.id, title: "Pay rent", plannedSprintStart: P.s2Start, slot: .thisSprint))),
        ]

        let ended = UndoInvalidationPolicy.barsEndedByBucketDeletion(bars: bars, bucketID: P.home.id,
                                                                     deletedTaskIDs: [P.renewPassport.id, payRent.id])

        XCTAssertEqual(Set(ended), [bars[1].id, bars[2].id])
    }

    func test_PL_bucketDeletion_otherBucket_endsNoSuggestionToast() {
        // Given Added and Skipped toasts for Work and Home tasks;
        // When the Inbox bucket is deleted with an unrelated task;
        // Then no suggestion toast ends.
        let bars = [bar(1, .undo(accepted)), bar(2, .undo(skipped))]

        let ended = UndoInvalidationPolicy.barsEndedByBucketDeletion(bars: bars, bucketID: TasksFixtures.inbox.id,
                                                                     deletedTaskIDs: [P.cleanGarage.id])

        XCTAssertEqual(ended, [])
    }

    // MARK: Which toast is shown (AC-7, AC-23, AC-45)

    func test_PL_AC23_addToast_namesTheSlot() {
        // Given Add toasts for the next sprint and for this sprint;
        // When their messages are built;
        // Then they read "Added to next sprint" and "Added to this sprint".
        XCTAssertEqual(TransientBarsDisplayMapper.message(for: accepted), "Added to next sprint")
        XCTAssertEqual(TransientBarsDisplayMapper.message(for: .acceptedSuggestion(taskID: P.taxReturn.id, title: "Tax return",
                                                                                     plannedSprintStart: P.s2Start, slot: .thisSprint)),
                       "Added to this sprint")
    }

    func test_PL_AC7_AC45_skipToast_namesTheTask() {
        // Given a Skip toast for Renew passport; When its message is built; Then it reads "Skipped “Renew passport”".
        XCTAssertEqual(TransientBarsDisplayMapper.message(for: skipped), "Skipped “Renew passport”")
    }

    func test_PL_AC23_AC45_suggestionToasts_listedAsUndoToasts() {
        // Given an Add and a Skip bar;
        // When the overlay's toasts are built;
        // Then both appear, in order, with their messages.
        let bars = [bar(1, .undo(accepted)), bar(2, .undo(skipped))]

        let toasts = TransientBarsDisplayMapper.toasts(from: bars)

        XCTAssertEqual(toasts.map(\.toast.id), bars.map(\.id))
        XCTAssertEqual(toasts.map(\.toast.message), ["Added to next sprint", "Skipped “Renew passport”"])
    }
}
