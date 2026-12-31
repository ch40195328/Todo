import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor `acceptSuggestion`, `skipSuggestion` and the undo of both through `undo(_:)` (PL TSD 5.3,
/// 5.4; BT TSD 5.4) with fake Managers. Today is the check day of sprint 1 (Fri 11 Jan 2030) unless stated;
/// the planned sprint is sprint 2 (Sun 13 Jan to Sat 26 Jan).
@MainActor
final class CoreInteractorPlanningCommandsTests: XCTestCase {

    private typealias P = PlanningFixtures

    private func onlyBar(_ graph: P.Graph, file: StaticString = #filePath, line: UInt = #line) -> TransientBar? {
        XCTAssertEqual(graph.bars.storedBars.count, 1, "exactly one bar", file: file, line: line)
        return graph.bars.storedBars.first
    }

    private func snapshot(_ graph: P.Graph, _ mode: PlanningEntry) async -> PlanningSnapshot? {
        let recorder = PlanningStreamRecorder(graph.interactor.planningUpdates(for: mode))
        defer { recorder.cancel() }
        return await recorder.waitForSnapshot()
    }

    // MARK: Accept (AC-6, AC-27, AC-23)

    func test_PL_AC6_accept_nextMode_oneWrite_inTheNextSprint_attributesKept_addedToast() async throws {
        // Given Tax return suggested in next-sprint planning;
        // When the user adds it;
        // Then exactly one task write stores it in the next sprint (membership Sun 13 Jan, count 0) with the
        // accepted mark, title, effort, deadline and bucket unchanged; the data change is recorded; and one
        // "Added to next sprint" toast for sprint 2 is shown.
        let graph = P.makeGraph(tasks: P.exampleTasks)

        try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)

        let expected = P.with(P.with(P.taxReturn, accepted: [P.s2Start]), membership: P.member(P.s2Start))
        XCTAssertEqual(graph.tasks.storedTask(P.taxReturn.id), expected)
        XCTAssertEqual(graph.tasks.userWriteCalls, [.update(P.taxReturn.id)])
        XCTAssertEqual(graph.bars.endOnDataChangeCalls, 1)
        XCTAssertEqual(onlyBar(graph)?.kind, .undo(.acceptedSuggestion(taskID: P.taxReturn.id, title: "Tax return",
                                                                       plannedSprintStart: P.s2Start, slot: .nextSprint)))
        XCTAssertEqual(SprintPlacementPolicy.placement(of: expected, currentSprint: P.sprint1), .nextSprint)
        XCTAssertEqual(graph.sprints.replaceCalls, 0, "planning never writes the schedule")
    }

    func test_PL_AC6_AC25_accept_leavesTheList_totalGrows_handled() async throws {
        // Given the example set (next-sprint total 1h);
        // When Tax return (4h) is added;
        // Then planning lists only Renew passport, the total is 5h and something is handled.
        let graph = P.makeGraph(tasks: P.exampleTasks)

        try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)

        let after = await snapshot(graph, .planNextSprint)
        XCTAssertEqual(after?.suggestions.map(\.task.id), [P.renewPassport.id])
        XCTAssertEqual(after?.total, EffortTotal(hours: 5, includesOpenEnded: false))
        XCTAssertEqual(after?.hasHandledSuggestions, true)
    }

    func test_PL_AC27_accept_thisMode_goesIntoTheActiveSprint_addedToThisSprintToast() async throws {
        // Given sprint 2 on day 1 and Tax return suggested in this-sprint planning;
        // When the user adds it;
        // Then it is stored in the active sprint (membership Sun 13 Jan = current start) with the mark,
        // and the toast is "Added to this sprint" for sprint 2.
        let graph = P.makeGraph(tasks: [P.taxReturn], schedule: P.inSprint2(evaluatedThrough: P.s2Start), today: P.s2Start)

        try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.thisTargetSprint2)

        let stored = graph.tasks.storedTask(P.taxReturn.id)
        XCTAssertEqual(stored, P.with(P.with(P.taxReturn, accepted: [P.s2Start]), membership: P.member(P.s2Start)))
        XCTAssertEqual(stored.map { SprintPlacementPolicy.placement(of: $0, currentSprint: P.sprint2) }, .thisSprint)
        XCTAssertEqual(graph.tasks.userWriteCalls, [.update(P.taxReturn.id)])
        XCTAssertEqual(onlyBar(graph)?.kind, .undo(.acceptedSuggestion(taskID: P.taxReturn.id, title: "Tax return",
                                                                       plannedSprintStart: P.s2Start, slot: .thisSprint)))
    }

    func test_PL_accept_prunesStaleMemoryKeys() async throws {
        // Given Tax return carrying a skip key from before sprint 1 (Mon 17 Dec 2029);
        // When it is added for sprint 2;
        // Then the stored memory is only accepted {Sun 13 Jan}.
        let stale = P.with(P.taxReturn, skipped: [P.day(2029, 12, 17)])
        let graph = P.makeGraph(tasks: [stale])

        try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)

        XCTAssertEqual(graph.tasks.storedTask(P.taxReturn.id)?.planningMemory, PlanningMemory(skipped: [], accepted: [P.s2Start]))
    }

    // MARK: Accept guards (AC-10, PL TSD 5.4 step 3)

    func test_PL_AC10_acceptTaskAlreadyInASprint_throwsNoLongerSuggested_noWrite_noToast() async {
        // Given Draft report (in sprint 1) and Book dentist (in the next sprint);
        // When either is accepted;
        // Then `PlanningError.noLongerSuggested` is thrown, nothing is written and no toast shows (no duplicate).
        let graph = P.makeGraph(tasks: P.exampleTasks)

        for task in [P.draftReport, P.bookDentist] {
            do {
                try await graph.interactor.acceptSuggestion(task.id, for: P.nextTargetSprint2)
                XCTFail("\(task.title): expected noLongerSuggested")
            } catch {
                XCTAssertEqual(error as? PlanningError, .noLongerSuggested, task.title)
            }
        }
        XCTAssertEqual(graph.tasks.userWriteCalls, [])
        XCTAssertEqual(graph.tasks.storedTasks, P.exampleTasks)
        XCTAssertEqual(graph.bars.storedBars, [])
    }

    func test_PL_acceptNoLongerSuggested_skippedOrOutsideOrExpired_throws_noWrite() async {
        // Given Tax return skipped for sprint 2, Order glasses due after sprint 2, and an expired task;
        // When each is accepted;
        // Then each throws `noLongerSuggested` and nothing is written.
        let expired = P.task(61, title: "Expired", deadline: .firm(P.day(2030, 1, 10)), expiredOn: P.day(2030, 1, 10))
        let tasks = [P.with(P.taxReturn, skipped: [P.s2Start]), P.orderGlasses, expired]
        let graph = P.makeGraph(tasks: tasks)

        for task in tasks {
            do {
                try await graph.interactor.acceptSuggestion(task.id, for: P.nextTargetSprint2)
                XCTFail("\(task.title): expected noLongerSuggested")
            } catch {
                XCTAssertEqual(error as? PlanningError, .noLongerSuggested, task.title)
            }
        }
        XCTAssertEqual(graph.tasks.userWriteCalls, [])
        XCTAssertEqual(graph.bars.storedBars, [])
    }

    func test_PL_acceptMissingTask_throwsTaskNotFound_noWrite() async {
        // Given Tax return was deleted while planning was open;
        // When it is accepted;
        // Then `TaskActionError.taskNotFound` is thrown and nothing is written.
        let graph = P.makeGraph(tasks: [P.renewPassport])

        do {
            try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)
            XCTFail("expected taskNotFound")
        } catch {
            XCTAssertEqual(error as? TaskActionError, .taskNotFound)
        }
        XCTAssertEqual(graph.tasks.userWriteCalls, [])
        XCTAssertEqual(graph.bars.storedBars, [])
    }

    // MARK: Each command evaluates the day first

    func test_PL_AC43_accept_evaluatesTheDayFirst() async throws {
        // Given today is Fri 11 Jan and the stored schedule is evaluated only through Thu 10 Jan;
        // When Tax return is accepted;
        // Then the day evaluation ran first (the schedule is stored through Fri 11 Jan) and the accept succeeded.
        let graph = P.makeGraph(tasks: [P.taxReturn], schedule: P.inSprint1(evaluatedThrough: P.day(2030, 1, 10)))

        try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)

        XCTAssertEqual(graph.sprints.storedSchedule, P.inSprint1(evaluatedThrough: P.checkDay))
        XCTAssertEqual(graph.tasks.storedTask(P.taxReturn.id)?.sprintMembership, P.member(P.s2Start))
    }

    func test_PL_AC43_accept_afterMidnightRollover_notYetEvaluated_throwsPlanningEnded_noUserWrite() async {
        // Given next-sprint planning for sprint 2 opened on Sat 12 Jan, and midnight passed: today is Sun 13 Jan
        // but the schedule is still sprint 1;
        // When Tax return is accepted for that target;
        // Then the day is evaluated first (the schedule is now sprint 2), the target no longer applies
        // (`PlanningError.planningEnded`), and no user write or toast happens.
        let graph = P.makeGraph(tasks: [P.taxReturn], schedule: P.inSprint1(evaluatedThrough: P.s1Last), today: P.s2Start)

        do {
            try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)
            XCTFail("expected planningEnded")
        } catch {
            XCTAssertEqual(error as? PlanningError, .planningEnded)
        }
        XCTAssertEqual(graph.sprints.storedSchedule?.currentSprint, P.sprint2)
        XCTAssertEqual(graph.tasks.userWriteCalls, [])
        XCTAssertEqual(graph.bars.storedBars, [])
    }

    func test_PL_AC38_skip_thisModeTargetOnDay3_throwsPlanningEnded_noWrite() async {
        // Given a this-sprint target for sprint 2 and today is day 3 (Tue 15 Jan);
        // When a skip is sent for it;
        // Then `planningEnded` is thrown and nothing is written.
        let graph = P.makeGraph(tasks: [P.taxReturn], schedule: P.inSprint2(evaluatedThrough: P.s2Day3), today: P.s2Day3)

        do {
            try await graph.interactor.skipSuggestion(P.taxReturn.id, for: P.thisTargetSprint2)
            XCTFail("expected planningEnded")
        } catch {
            XCTAssertEqual(error as? PlanningError, .planningEnded)
        }
        XCTAssertEqual(graph.tasks.userWriteCalls, [])
    }

    func test_PL_skip_evaluatesTheDayFirst() async throws {
        // Given the schedule is evaluated only through Thu 10 Jan and today is Fri 11 Jan;
        // When Renew passport is skipped;
        // Then the schedule is stored through Fri 11 Jan and the skip is stored.
        let graph = P.makeGraph(tasks: [P.renewPassport], schedule: P.inSprint1(evaluatedThrough: P.day(2030, 1, 10)))

        try await graph.interactor.skipSuggestion(P.renewPassport.id, for: P.nextTargetSprint2)

        XCTAssertEqual(graph.sprints.storedSchedule, P.inSprint1(evaluatedThrough: P.checkDay))
        XCTAssertEqual(graph.tasks.storedTask(P.renewPassport.id), P.with(P.renewPassport, skipped: [P.s2Start]))
    }

    // MARK: Skip (AC-7, AC-45)

    func test_PL_AC7_skip_oneWrite_onlyTheMark_skippedToast_notListed() async throws {
        // Given Renew passport suggested;
        // When the user skips it;
        // Then exactly one write stores only the skip mark for sprint 2 (no membership, nothing else changed);
        // the data change is recorded; one "Skipped “Renew passport”" toast shows; planning no longer lists it.
        let graph = P.makeGraph(tasks: P.exampleTasks)

        try await graph.interactor.skipSuggestion(P.renewPassport.id, for: P.nextTargetSprint2)

        XCTAssertEqual(graph.tasks.storedTask(P.renewPassport.id), P.with(P.renewPassport, skipped: [P.s2Start]))
        XCTAssertEqual(graph.tasks.userWriteCalls, [.update(P.renewPassport.id)])
        XCTAssertEqual(graph.bars.endOnDataChangeCalls, 1)
        XCTAssertEqual(onlyBar(graph)?.kind, .undo(.skippedSuggestion(taskID: P.renewPassport.id, title: "Renew passport",
                                                                      plannedSprintStart: P.s2Start)))
        let after = await snapshot(graph, .planNextSprint)
        XCTAssertEqual(after?.suggestions.map(\.task.id), [P.taxReturn.id])
        XCTAssertEqual(after?.total, EffortTotal(hours: 1, includesOpenEnded: false), "a skip does not change the total")
    }

    func test_PL_AC10_skipTaskInASprint_throwsNoLongerSuggested_noWrite() async {
        // Given Book dentist in the next sprint;
        // When it is skipped;
        // Then `noLongerSuggested` is thrown and nothing is written.
        let graph = P.makeGraph(tasks: [P.bookDentist])

        do {
            try await graph.interactor.skipSuggestion(P.bookDentist.id, for: P.nextTargetSprint2)
            XCTFail("expected noLongerSuggested")
        } catch {
            XCTAssertEqual(error as? PlanningError, .noLongerSuggested)
        }
        XCTAssertEqual(graph.tasks.userWriteCalls, [])
        XCTAssertEqual(graph.bars.storedBars, [])
    }

    func test_PL_AC45_skipToastEndsWithoutUndo_skipStays_notSuggestedAgain() async throws {
        // Given Renew passport was skipped;
        // When the toast's time passes without a tap (the bar goes away);
        // Then the skip stays: the task is still marked and not listed, and the card does not count it.
        let graph = P.makeGraph(tasks: [P.renewPassport])
        try await graph.interactor.skipSuggestion(P.renewPassport.id, for: P.nextTargetSprint2)

        await graph.bars.dismiss(graph.bars.storedBars.map(\.id))

        XCTAssertEqual(graph.tasks.storedTask(P.renewPassport.id)?.planningMemory.skipped, [P.s2Start])
        let after = await snapshot(graph, .planNextSprint)
        XCTAssertEqual(after?.suggestions, [])
        XCTAssertEqual(CoreInteractor.nextSprintSuggestions(tasks: graph.tasks.storedTasks, buckets: P.allBuckets,
                                                            schedule: P.inSprint1(evaluatedThrough: P.checkDay), today: P.checkDay), [])
    }

    // MARK: Undo (AC-23, AC-45)

    func test_PL_AC23_undoAccept_restoresExactly_toastGone_listedAgain() async throws {
        // Given Tax return was added;
        // When the "Added to next sprint" toast's Undo is used;
        // Then the stored task equals Tax return before the add (no sprint, no mark), the toast is gone,
        // and planning lists it again in its place.
        let graph = P.makeGraph(tasks: P.exampleTasks)
        try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)
        let bar = try XCTUnwrap(onlyBar(graph))

        try await graph.interactor.undo(bar.id)

        XCTAssertEqual(graph.tasks.storedTask(P.taxReturn.id), P.taxReturn)
        XCTAssertEqual(graph.bars.storedBars, [])
        let after = await snapshot(graph, .planNextSprint)
        XCTAssertEqual(after?.suggestions.map(\.task.id), [P.taxReturn.id, P.renewPassport.id])
        XCTAssertEqual(after?.hasHandledSuggestions, false)
        XCTAssertEqual(after?.total, EffortTotal(hours: 1, includesOpenEnded: false))
    }

    func test_PL_AC45_undoSkip_restoresExactly_listedAgain_cardCountsItAgain() async throws {
        // Given Renew passport was skipped;
        // When the "Skipped" toast's Undo is used;
        // Then the stored task equals Renew passport before the skip, the toast is gone, it is listed again,
        // and the card's count includes it.
        let graph = P.makeGraph(tasks: P.exampleTasks)
        try await graph.interactor.skipSuggestion(P.renewPassport.id, for: P.nextTargetSprint2)
        let bar = try XCTUnwrap(onlyBar(graph))

        try await graph.interactor.undo(bar.id)

        XCTAssertEqual(graph.tasks.storedTask(P.renewPassport.id), P.renewPassport)
        XCTAssertEqual(graph.bars.storedBars, [])
        let after = await snapshot(graph, .planNextSprint)
        XCTAssertEqual(after?.suggestions.map(\.task.id), [P.taxReturn.id, P.renewPassport.id])
        XCTAssertEqual(CoreInteractor.nextSprintSuggestions(tasks: graph.tasks.storedTasks, buckets: P.allBuckets,
                                                            schedule: P.inSprint1(evaluatedThrough: P.checkDay), today: P.checkDay).count, 2)
    }

    func test_PL_AC23_undoAccept_afterRollover_stillTargetsThePlannedSprint_leavesTheActiveSprint() async throws {
        // Given Tax return added to the next sprint on Sat 12 Jan, and the sprint rolled over to sprint 2 with
        // the toast still live (held by VoiceOver);
        // When Undo is used on Sun 13 Jan;
        // Then the task leaves sprint 2 (now the active sprint) and its mark is cleared: it equals Tax return
        // before the add, and this-sprint planning lists it.
        let graph = P.makeGraph(tasks: [P.taxReturn], schedule: P.inSprint1(evaluatedThrough: P.s1Last), today: P.s1Last,
                                assistiveTechnologyRunning: true)
        try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)
        let bar = try XCTUnwrap(onlyBar(graph))
        graph.day.setToday(P.s2Start)
        await graph.interactor.evaluateDay()
        XCTAssertEqual(graph.sprints.storedSchedule?.currentSprint, P.sprint2)

        try await graph.interactor.undo(bar.id)

        XCTAssertEqual(graph.tasks.storedTask(P.taxReturn.id), P.taxReturn)
        let after = await snapshot(graph, .planThisSprint)
        XCTAssertEqual(after?.suggestions.map(\.task.id), [P.taxReturn.id])
    }

    func test_PL_AC45_undoSkip_afterRollover_removesTheSprint2Key_listedInThisSprintPlanning() async throws {
        // Given Renew passport skipped for sprint 2 on Sat 12 Jan, then the sprint rolled over with the toast held;
        // When Undo is used on Sun 13 Jan;
        // Then the skip key is gone and this-sprint planning lists it.
        let graph = P.makeGraph(tasks: [P.renewPassport], schedule: P.inSprint1(evaluatedThrough: P.s1Last), today: P.s1Last,
                                assistiveTechnologyRunning: true)
        try await graph.interactor.skipSuggestion(P.renewPassport.id, for: P.nextTargetSprint2)
        let bar = try XCTUnwrap(onlyBar(graph))
        graph.day.setToday(P.s2Start)
        await graph.interactor.evaluateDay()

        try await graph.interactor.undo(bar.id)

        XCTAssertEqual(graph.tasks.storedTask(P.renewPassport.id), P.renewPassport)
        let after = await snapshot(graph, .planThisSprint)
        XCTAssertEqual(after?.suggestions.map(\.task.id), [P.renewPassport.id])
    }

    func test_PL_AC23_undoAccept_taskDeletedMeanwhile_writesNothing() async throws {
        // Given Tax return was added, then deleted elsewhere (its toast still live);
        // When the Add toast's Undo is used;
        // Then nothing is restored or written for it (the helper finds no task).
        let graph = P.makeGraph(tasks: [P.taxReturn, P.renewPassport])
        try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)
        let bar = try XCTUnwrap(onlyBar(graph))
        graph.tasks.setTasks([P.renewPassport])
        let callsBefore = graph.tasks.userWriteCalls

        try? await graph.interactor.undo(bar.id)

        XCTAssertNil(graph.tasks.storedTask(P.taxReturn.id))
        XCTAssertEqual(graph.tasks.userWriteCalls, callsBefore)
    }

    // MARK: Save errors (AC-21)

    func test_PL_AC21_acceptFails_throwsPersistenceError_noToast_earlierChoiceKept_retrySucceeds() async throws {
        // Given Renew passport was skipped successfully;
        // When adding Tax return fails to save, and then the user retries after the store recovers;
        // Then the failure throws `PersistenceError.saveFailed` with no toast and Tax return unchanged, the skip
        // of Renew passport is kept, and the retry stores Tax return in the next sprint.
        let graph = P.makeGraph(tasks: [P.taxReturn, P.renewPassport])
        try await graph.interactor.skipSuggestion(P.renewPassport.id, for: P.nextTargetSprint2)
        let barsBefore = graph.bars.storedBars
        graph.tasks.failUpdate(with: .saveFailed)

        do {
            try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)
            XCTFail("expected saveFailed")
        } catch {
            XCTAssertEqual(error as? PersistenceError, .saveFailed)
        }
        XCTAssertEqual(graph.bars.storedBars, barsBefore, "no new toast after a failed save")
        XCTAssertEqual(graph.tasks.storedTask(P.taxReturn.id), P.taxReturn)
        XCTAssertEqual(graph.tasks.storedTask(P.renewPassport.id), P.with(P.renewPassport, skipped: [P.s2Start]))

        graph.tasks.failUpdate(with: nil)
        try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)
        XCTAssertEqual(graph.tasks.storedTask(P.taxReturn.id)?.sprintMembership, P.member(P.s2Start))
    }

    func test_PL_AC21_skipFails_throwsPersistenceError_noToast_unchanged() async {
        // Given the store fails to save;
        // When Renew passport is skipped;
        // Then `saveFailed` is thrown, the task is unchanged and no toast shows.
        let graph = P.makeGraph(tasks: [P.renewPassport])
        graph.tasks.failUpdate(with: .saveFailed)

        do {
            try await graph.interactor.skipSuggestion(P.renewPassport.id, for: P.nextTargetSprint2)
            XCTFail("expected saveFailed")
        } catch {
            XCTAssertEqual(error as? PersistenceError, .saveFailed)
        }
        XCTAssertEqual(graph.tasks.storedTask(P.renewPassport.id), P.renewPassport)
        XCTAssertEqual(graph.bars.storedBars, [])
        XCTAssertEqual(graph.bars.endOnDataChangeCalls, 0, "a failed write is not a data change")
    }

    // MARK: Toast timing with assistive technology (AC-42, AC-44)

    func test_PL_AC42_withAT_addToastHasNoTimeout_nextSkipEndsIt() async throws {
        // Given VoiceOver or Switch Control is running;
        // When Tax return is added, then Renew passport is skipped;
        // Then the Add toast had no timeout and ended on a data change, and after the skip only the Skip toast is live.
        let graph = P.makeGraph(tasks: [P.taxReturn, P.renewPassport], assistiveTechnologyRunning: true)
        try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)
        let addBar = try XCTUnwrap(onlyBar(graph))
        XCTAssertEqual(graph.bars.window(of: addBar.id), TransientBarWindow(timeout: nil, endsOnDataChange: true))

        try await graph.interactor.skipSuggestion(P.renewPassport.id, for: P.nextTargetSprint2)

        XCTAssertEqual(graph.bars.storedKinds, [.undo(.skippedSuggestion(taskID: P.renewPassport.id, title: "Renew passport",
                                                                         plannedSprintStart: P.s2Start))])
    }

    func test_PL_AC42_withoutAT_toastsLastSixSeconds_andStack() async throws {
        // Given no assistive technology;
        // When Tax return is added and Renew passport skipped;
        // Then both toasts are live, each with a 6-second window that does not end on a data change.
        let graph = P.makeGraph(tasks: [P.taxReturn, P.renewPassport])
        try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)
        try await graph.interactor.skipSuggestion(P.renewPassport.id, for: P.nextTargetSprint2)

        XCTAssertEqual(graph.bars.storedBars.count, 2)
        for bar in graph.bars.storedBars {
            XCTAssertEqual(graph.bars.window(of: bar.id), TransientBarWindow(timeout: .seconds(6), endsOnDataChange: false))
        }
    }

    func test_PL_AC44_withAT_openingAndClosingPlanning_doesNotEndTheToast() async throws {
        // Given VoiceOver is running and an Add toast is live;
        // When planning is followed and closed (and reopened), with no data change;
        // Then the toast is still live and undo still works.
        let graph = P.makeGraph(tasks: [P.taxReturn, P.renewPassport], assistiveTechnologyRunning: true)
        try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)
        let bar = try XCTUnwrap(onlyBar(graph))

        _ = await snapshot(graph, .planNextSprint)
        _ = await snapshot(graph, .planNextSprint)

        XCTAssertEqual(graph.bars.storedBars.map(\.id), [bar.id])
        try await graph.interactor.undo(bar.id)
        XCTAssertEqual(graph.tasks.storedTask(P.taxReturn.id), P.taxReturn)
    }

    // MARK: Bucket deletion ends planning toasts (BT AC-51)

    func test_PL_bucketDeletion_endsTheAddedAndSkippedToastsOfItsTasks() async throws {
        // Given Tax return (Work) was added and Renew passport (Home) was skipped, both toasts live;
        // When the Home bucket is deleted;
        // Then the Skipped toast ends; the Added toast for the Work task and the bucket's own toast remain.
        let graph = P.makeGraph(tasks: [P.taxReturn, P.renewPassport])
        try await graph.interactor.acceptSuggestion(P.taxReturn.id, for: P.nextTargetSprint2)
        try await graph.interactor.skipSuggestion(P.renewPassport.id, for: P.nextTargetSprint2)

        try await graph.interactor.deleteBucket(P.home.id)

        let kinds = graph.bars.storedKinds
        XCTAssertEqual(kinds.count, 2)
        XCTAssertEqual(kinds.first, .undo(.acceptedSuggestion(taskID: P.taxReturn.id, title: "Tax return",
                                                              plannedSprintStart: P.s2Start, slot: .nextSprint)))
        guard case .undo(.deletedBucket(let bucket, _, _))? = kinds.last else {
            return XCTFail("expected the bucket deletion toast last, got \(String(describing: kinds.last))")
        }
        XCTAssertEqual(bucket.id, P.home.id)
    }

    // MARK: Skipping is not final (AC-20); planning never moves the schedule (AC-11, AC-13)

    func test_PL_AC20_skippedTask_pulledByThePicker_addedNormally_sentBack_stillNotSuggested() async throws {
        // Given Renew passport was skipped for sprint 2;
        // When the user adds it to the next sprint through the picker, then sends it back to its bucket;
        // Then it was added like any task (membership Sun 13 Jan), and after sending back it is still not
        // suggested for sprint 2 (the skip stays).
        let graph = P.makeGraph(tasks: [P.renewPassport])
        try await graph.interactor.skipSuggestion(P.renewPassport.id, for: P.nextTargetSprint2)

        try await graph.interactor.addToSprint([P.renewPassport.id], slot: .nextSprint)
        XCTAssertEqual(graph.tasks.storedTask(P.renewPassport.id)?.sprintMembership, P.member(P.s2Start))

        try await graph.interactor.sendBackToBucket(P.renewPassport.id)

        XCTAssertNil(graph.tasks.storedTask(P.renewPassport.id)?.sprintMembership)
        let after = await snapshot(graph, .planNextSprint)
        XCTAssertEqual(after?.suggestions, [])
    }

    func test_PL_AC11_AC13_skipAndClose_thenTheSprintEnds_rolloverOnSchedule_tasksUnchanged() async throws {
        // Given on Sat 12 Jan Renew passport was skipped and Tax return left untouched, and planning was closed;
        // When the day becomes Sun 13 Jan and the day evaluation runs;
        // Then sprint 2 starts on schedule, Tax return is exactly as before (not added, not skipped), and Renew
        // passport differs only by its skip mark.
        let graph = P.makeGraph(tasks: [P.taxReturn, P.renewPassport], schedule: P.inSprint1(evaluatedThrough: P.s1Last), today: P.s1Last)
        try await graph.interactor.skipSuggestion(P.renewPassport.id, for: P.nextTargetSprint2)
        _ = await snapshot(graph, .planNextSprint)

        graph.day.setToday(P.s2Start)
        await graph.interactor.evaluateDay()

        XCTAssertEqual(graph.sprints.storedSchedule, P.inSprint2(evaluatedThrough: P.s2Start))
        XCTAssertEqual(graph.tasks.storedTask(P.taxReturn.id), P.taxReturn)
        XCTAssertEqual(graph.tasks.storedTask(P.renewPassport.id), P.with(P.renewPassport, skipped: [P.s2Start]))
    }
}
