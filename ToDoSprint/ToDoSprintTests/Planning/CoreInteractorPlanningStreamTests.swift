import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor `planningUpdates(for:)` and the card's `nextSprintSuggestions(...)` (PL TSD 5.4 "Snapshot
/// stream", PL TSD 3) with fake Managers. Sprint 1 runs Sun 30 Dec 2029 to Sat 12 Jan 2030 (check day Fri
/// 11 Jan); sprint 2 Sun 13 Jan to Sat 26 Jan. A day change is simulated as the app does it: the day
/// moves, then the day evaluation stores the evaluated schedule (snapshot gating, SP TSD 5.4).
@MainActor
final class CoreInteractorPlanningStreamTests: XCTestCase {

    private typealias P = PlanningFixtures

    private func record(_ graph: P.Graph, _ mode: PlanningEntry) -> PlanningStreamRecorder {
        let recorder = PlanningStreamRecorder(graph.interactor.planningUpdates(for: mode))
        addTeardownBlock { @MainActor in recorder.cancel() }
        return recorder
    }

    // MARK: Next-sprint mode content (AC-1, AC-2, AC-3, AC-10, AC-25, AC-34, AC-39)

    func test_PL_AC1_AC25_AC39_nextMode_checkDay_listsEligibleTasks_totalCountsOnlyTheNextSprint() async {
        // Given the UX example set on the check day of sprint 1 (Fri 11 Jan);
        // When next-sprint planning is followed;
        // Then the first snapshot plans sprint 2 and lists Tax return then Renew passport (placed none, with
        // bucket names); Order glasses (day after), Return parcel (current sprint), Draft report (in sprint 1),
        // Book dentist and Clean garage (Someday) are not listed; the total is 1h (Book dentist only, Draft
        // report undecided is not counted); something exists; nothing handled.
        let graph = P.makeGraph(tasks: P.exampleTasks)
        let recorder = record(graph, .planNextSprint)

        let snapshot = await recorder.waitForSnapshot()

        XCTAssertEqual(snapshot, PlanningSnapshot(
            today: P.checkDay,
            window: P.nextWindowSprint2,
            suggestions: [
                PlacedTask(task: P.taxReturn, placement: .none, bucketName: "Work"),
                PlacedTask(task: P.renewPassport, placement: .none, bucketName: "Home"),
            ],
            total: EffortTotal(hours: 1, includesOpenEnded: false),
            hasHandledSuggestions: false,
            hasAnyTask: true
        ))
    }

    func test_PL_AC28_AC33_nextMode_onRequestBeforeTheCheckDay_worksTheSame() async {
        // Given the example set on day 5 of sprint 1 (Thu 3 Jan), before the check day;
        // When next-sprint planning is opened on request;
        // Then it plans sprint 2 and lists the same suggestions as from the card.
        let graph = P.makeGraph(tasks: P.exampleTasks, today: P.s1Day5)
        let recorder = record(graph, .planNextSprint)

        let snapshot = await recorder.waitForSnapshot()

        XCTAssertEqual(snapshot?.window, P.nextWindowSprint2)
        XCTAssertEqual(snapshot?.suggestions.map(\.task.id), [P.taxReturn.id, P.renewPassport.id])
    }

    func test_PL_AC14_nextMode_nothingDue_noSuggestions_nothingHandled_tasksExist() async {
        // Given only tasks not due inside sprint 2 or already in a sprint;
        // When next-sprint planning is shown on request;
        // Then no suggestion is listed, nothing is handled, and tasks exist (the "nothing due" state).
        let graph = P.makeGraph(tasks: [P.orderGlasses, P.returnParcel, P.draftReport, P.bookDentist, P.cleanGarage])
        let recorder = record(graph, .planNextSprint)

        let snapshot = await recorder.waitForSnapshot()

        XCTAssertEqual(snapshot?.suggestions, [])
        XCTAssertEqual(snapshot?.hasHandledSuggestions, false)
        XCTAssertEqual(snapshot?.hasAnyTask, true)
    }

    func test_PL_noTasksAtAll_snapshotSaysNoTask_zeroTotal() async {
        // Given no task anywhere;
        // When next-sprint planning is shown;
        // Then there is no suggestion, the total is 0h and `hasAnyTask` is false ("No tasks yet").
        let graph = P.makeGraph(tasks: [])
        let recorder = record(graph, .planNextSprint)

        let snapshot = await recorder.waitForSnapshot()

        XCTAssertEqual(snapshot?.suggestions, [])
        XCTAssertEqual(snapshot?.total, .zero)
        XCTAssertEqual(snapshot?.hasAnyTask, false)
    }

    func test_PL_AC41_allSkippedOrAccepted_noSuggestions_hasHandled() async {
        // Given Tax return skipped for sprint 2 and Renew passport accepted into sprint 2;
        // When next-sprint planning is shown;
        // Then no suggestion is listed, handled is true, and the total is 3h (Renew passport).
        let accepted = P.with(P.with(P.renewPassport, accepted: [P.s2Start]), membership: P.member(P.s2Start))
        let graph = P.makeGraph(tasks: [P.with(P.taxReturn, skipped: [P.s2Start]), accepted])
        let recorder = record(graph, .planNextSprint)

        let snapshot = await recorder.waitForSnapshot()

        XCTAssertEqual(snapshot?.suggestions, [])
        XCTAssertEqual(snapshot?.hasHandledSuggestions, true)
        XCTAssertEqual(snapshot?.total, EffortTotal(hours: 3, includesOpenEnded: false))
    }

    func test_PL_AC19_acceptedTaskWithDeadlineMovedOut_staysInTheSprintAndTheTotal() async {
        // Given Tax return accepted into sprint 2 whose deadline was later edited to Sat 9 Feb (outside);
        // When next-sprint planning is shown;
        // Then it is not a suggestion (it is in a sprint) and the total still counts its 4h.
        var moved = P.with(P.with(P.taxReturn, accepted: [P.s2Start]), membership: P.member(P.s2Start))
        moved.deadline = .firm(P.s3Last)
        let graph = P.makeGraph(tasks: [moved, P.renewPassport])
        let recorder = record(graph, .planNextSprint)

        let snapshot = await recorder.waitForSnapshot()

        XCTAssertEqual(snapshot?.suggestions.map(\.task.id), [P.renewPassport.id])
        XCTAssertEqual(snapshot?.total, EffortTotal(hours: 4, includesOpenEnded: false))
    }

    // MARK: This-sprint mode (AC-27, AC-36, AC-39, AC-46)

    func test_PL_AC36_AC46_thisMode_day2_listsFromToday_totalCountsActiveSprintIncludingDone() async {
        // Given sprint 2 on day 2 (Mon 14 Jan), with: Soft due today in no sprint; Tax return (Wed 16 Jan);
        // Order glasses (Sun 27 Jan); a task due Sun 13 Jan in Expired; a 3h open task and a 2h done task in sprint 2;
        // When this-sprint planning is followed;
        // Then the window is Mon 14 Jan to Sat 26 Jan with slot This sprint; the suggestions are due-today then
        // Tax return; the total is 5h (open and done of the active sprint).
        let dueToday = P.task(31, title: "Due today", effort: 1, deadline: .soft(P.s2Day2))
        let expired = P.task(32, title: "Expired", deadline: .firm(P.s2Start), expiredOn: P.s2Start)
        let inSprint = P.task(33, title: "In sprint", effort: 3, deadline: .soft(P.sun20Jan), membership: P.member(P.s2Start))
        let doneInSprint = P.task(34, title: "Done", effort: 2, status: .done(on: P.s2Start), membership: P.member(P.s2Start))
        let graph = P.makeGraph(tasks: [P.taxReturn, dueToday, P.orderGlasses, expired, inSprint, doneInSprint],
                                schedule: P.inSprint2(evaluatedThrough: P.s2Day2), today: P.s2Day2)
        let recorder = record(graph, .planThisSprint)

        let snapshot = await recorder.waitForSnapshot()

        XCTAssertEqual(snapshot?.window, P.thisWindowSprint2(today: P.s2Day2))
        XCTAssertEqual(snapshot?.suggestions.map(\.task.id), [dueToday.id, P.taxReturn.id])
        XCTAssertEqual(snapshot?.total, EffortTotal(hours: 5, includesOpenEnded: false))
    }

    func test_PL_AC39_afterRollover_carriedTasksCountInTheActiveSprintTotal() async {
        // Given sprint 2 on day 1 where Draft report (5h) was carried in (count 1) and Book dentist (1h) moved in;
        // When this-sprint planning is shown;
        // Then the total includes both: 6h.
        let carried = P.with(P.draftReport, membership: P.member(P.s2Start, carried: 1))
        let graph = P.makeGraph(tasks: [carried, P.bookDentist, P.taxReturn],
                                schedule: P.inSprint2(evaluatedThrough: P.s2Start), today: P.s2Start)
        let recorder = record(graph, .planThisSprint)

        let snapshot = await recorder.waitForSnapshot()

        XCTAssertEqual(snapshot?.total, EffortTotal(hours: 6, includesOpenEnded: false))
    }

    func test_PL_AC7_AC47_thisMode_skipFromNextModeApplies_untouchedSuggestionListedAgain() async {
        // Given sprint 2 day 1, Tax return skipped earlier in next-sprint planning for sprint 2, and Renew passport
        // left untouched when planning was closed;
        // When this-sprint planning is shown;
        // Then only Renew passport is listed (untouched is not skipped; the skip is for the same sprint).
        let graph = P.makeGraph(tasks: [P.with(P.taxReturn, skipped: [P.s2Start]), P.renewPassport],
                                schedule: P.inSprint2(evaluatedThrough: P.s2Start), today: P.s2Start)
        let recorder = record(graph, .planThisSprint)

        let snapshot = await recorder.waitForSnapshot()

        XCTAssertEqual(snapshot?.suggestions.map(\.task.id), [P.renewPassport.id])
        XCTAssertEqual(snapshot?.hasHandledSuggestions, true)
    }

    // MARK: Mode not available: .ended (AC-27, AC-38)

    func test_PL_AC38_thisMode_inSprint1_emitsEndedAndFinishes() async {
        // Given sprint 1 (the first sprint of the app) on day 1;
        // When this-sprint planning is requested;
        // Then the stream emits `.ended` only and finishes.
        let graph = P.makeGraph(tasks: P.exampleTasks, schedule: P.inSprint1(evaluatedThrough: P.s1Start), today: P.s1Start)
        let recorder = record(graph, .planThisSprint)

        let ended = await recorder.waitForEndedAndFinished()

        XCTAssertTrue(ended)
        XCTAssertEqual(recorder.values, [.ended])
    }

    func test_PL_AC38_thisMode_openedOnDay3_emitsEndedAndFinishes() async {
        // Given sprint 2 on day 3 (Tue 15 Jan);
        // When this-sprint planning is requested (for example the menu was opened just before midnight);
        // Then the stream emits `.ended` only and finishes.
        let graph = P.makeGraph(tasks: P.exampleTasks, schedule: P.inSprint2(evaluatedThrough: P.s2Day3), today: P.s2Day3)
        let recorder = record(graph, .planThisSprint)

        let ended = await recorder.waitForEndedAndFinished()

        XCTAssertTrue(ended)
        XCTAssertEqual(recorder.values, [.ended])
    }

    func test_PL_AC27_nextMode_onSprint2Day1_emitsEnded() async {
        // Given sprint 2 on day 1, where the offer is "Plan this sprint";
        // When next-sprint planning is requested;
        // Then the stream emits `.ended` only and finishes.
        let graph = P.makeGraph(tasks: P.exampleTasks, schedule: P.inSprint2(evaluatedThrough: P.s2Start), today: P.s2Start)
        let recorder = record(graph, .planNextSprint)

        let ended = await recorder.waitForEndedAndFinished()

        XCTAssertTrue(ended)
        XCTAssertEqual(recorder.values, [.ended])
    }

    // MARK: Day changes (AC-43)

    func test_PL_AC27_AC43_thisMode_day2ToDay3_emitsEndedAndFinishes() async {
        // Given this-sprint planning open on day 2 of sprint 2 with a first snapshot;
        // When the day moves to day 3 and the evaluation stores the schedule through Tue 15 Jan;
        // Then the stream emits `.ended` and finishes.
        let graph = P.makeGraph(tasks: [P.taxReturn], schedule: P.inSprint2(evaluatedThrough: P.s2Day2), today: P.s2Day2)
        let recorder = record(graph, .planThisSprint)
        _ = await recorder.waitForSnapshot()

        graph.day.setToday(P.s2Day3)
        graph.sprints.setSchedule(P.inSprint2(evaluatedThrough: P.s2Day3))

        let ended = await recorder.waitForEndedAndFinished()
        XCTAssertTrue(ended)
        XCTAssertEqual(recorder.values.last, .ended)
    }

    func test_PL_AC43_nextMode_rolloverIntoTheNextSprint_emitsEnded() async {
        // Given next-sprint planning open on the last day of sprint 1;
        // When midnight passes and the evaluation rolls over into sprint 2;
        // Then the stream emits `.ended` and finishes (the planned sprint is now the active one).
        let graph = P.makeGraph(tasks: [P.taxReturn], schedule: P.inSprint1(evaluatedThrough: P.s1Last), today: P.s1Last)
        let recorder = record(graph, .planNextSprint)
        _ = await recorder.waitForSnapshot()

        graph.day.setToday(P.s2Start)
        graph.sprints.setSchedule(P.inSprint2(evaluatedThrough: P.s2Start))

        let ended = await recorder.waitForEndedAndFinished()
        XCTAssertTrue(ended)
    }

    func test_PL_AC26_AC43_thisMode_day1ToDay2_windowMoves_expiredSuggestionLeaves() async {
        // Given this-sprint planning on day 1 of sprint 2, listing a Soft task due Sun 13 Jan and Tax return;
        // When the day moves to Mon 14 Jan and the evaluation moves the Sun 13 Jan task into Expired;
        // Then the next snapshot has the window from Mon 14 Jan and lists only Tax return.
        let dueDay1 = P.task(41, title: "Due day 1", deadline: .soft(P.s2Start))
        let graph = P.makeGraph(tasks: [dueDay1, P.taxReturn], schedule: P.inSprint2(evaluatedThrough: P.s2Start), today: P.s2Start)
        let recorder = record(graph, .planThisSprint)
        let first = await recorder.waitForSnapshot()
        XCTAssertEqual(first?.suggestions.map(\.task.id), [dueDay1.id, P.taxReturn.id])

        var expired = dueDay1
        expired.expiredOn = P.s2Start
        graph.day.setToday(P.s2Day2)
        graph.tasks.setTasks([expired, P.taxReturn])
        graph.sprints.setSchedule(P.inSprint2(evaluatedThrough: P.s2Day2))

        let moved = await recorder.waitForSnapshot { $0.today == P.s2Day2 && $0.suggestions.count == 1 }
        XCTAssertEqual(moved?.window, P.thisWindowSprint2(today: P.s2Day2))
        XCTAssertEqual(moved?.suggestions.map(\.task.id), [P.taxReturn.id])
        XCTAssertFalse(recorder.sawEnded, "same mode and same planned sprint: the screen stays")
    }

    func test_PL_snapshotGating_noSnapshotUntilTheDayIsEvaluated() async {
        // Given today is Fri 11 Jan but the stored schedule is evaluated only through Thu 10 Jan;
        // When next-sprint planning is followed;
        // Then nothing is emitted until the evaluation stores the schedule through Fri 11 Jan, then a snapshot comes.
        let graph = P.makeGraph(tasks: P.exampleTasks, schedule: P.inSprint1(evaluatedThrough: P.day(2030, 1, 10)), today: P.checkDay)
        let recorder = record(graph, .planNextSprint)

        let early = await recorder.waitForSnapshot(timeout: .milliseconds(300))
        XCTAssertNil(early)
        XCTAssertEqual(recorder.values, [])

        graph.sprints.setSchedule(P.inSprint1(evaluatedThrough: P.checkDay))

        let snapshot = await recorder.waitForSnapshot()
        XCTAssertEqual(snapshot?.today, P.checkDay)
    }

    // MARK: Live changes (AC-18, AC-40)

    func test_PL_AC18_suggestionDeleted_orDeadlineMovedOut_leavesTheList() async {
        // Given next-sprint planning listing Tax return and Renew passport;
        // When Tax return is deleted and Renew passport's deadline is moved to Sun 27 Jan (outside);
        // Then the list becomes empty.
        let graph = P.makeGraph(tasks: [P.taxReturn, P.renewPassport])
        let recorder = record(graph, .planNextSprint)
        _ = await recorder.waitForSnapshot { $0.suggestions.count == 2 }

        var moved = P.renewPassport
        moved.deadline = .soft(P.s3Start)
        graph.tasks.setTasks([moved])

        let snapshot = await recorder.waitForSnapshot { $0.suggestions.isEmpty }
        XCTAssertEqual(snapshot?.suggestions, [])
    }

    func test_PL_AC18_deadlineMovedToSomeday_leavesTheList() async {
        // Given Tax return listed; When its deadline becomes Someday; Then it leaves the list.
        let graph = P.makeGraph(tasks: [P.taxReturn])
        let recorder = record(graph, .planNextSprint)
        _ = await recorder.waitForSnapshot { $0.suggestions.count == 1 }

        var someday = P.taxReturn
        someday.deadline = .someday
        graph.tasks.setTasks([someday])

        let snapshot = await recorder.waitForSnapshot { $0.suggestions.isEmpty }
        XCTAssertNotNil(snapshot)
    }

    func test_PL_AC40_deadlineEditedIntoTheNextSprint_appearsAtItsOrderedPlace() async {
        // Given next-sprint planning listing Tax return (Wed 16 Jan);
        // When Clean garage gets a Firm deadline of Sun 13 Jan;
        // Then it appears first.
        let graph = P.makeGraph(tasks: [P.taxReturn, P.cleanGarage])
        let recorder = record(graph, .planNextSprint)
        _ = await recorder.waitForSnapshot { $0.suggestions.count == 1 }

        var edited = P.cleanGarage
        edited.deadline = .firm(P.s2Start)
        graph.tasks.setTasks([P.taxReturn, edited])

        let snapshot = await recorder.waitForSnapshot { $0.suggestions.count == 2 }
        XCTAssertEqual(snapshot?.suggestions.map(\.task.id), [P.cleanGarage.id, P.taxReturn.id])
    }

    func test_PL_bucketRenamed_suggestionShowsTheNewBucketName() async {
        // Given Tax return listed with bucket "Work";
        // When the Work bucket is renamed "Office";
        // Then the suggestion shows "Office".
        let graph = P.makeGraph(tasks: [P.taxReturn])
        let recorder = record(graph, .planNextSprint)
        _ = await recorder.waitForSnapshot { $0.suggestions.first?.bucketName == "Work" }

        var renamed = P.work
        renamed.name = "Office"
        graph.buckets.setBuckets([TasksFixtures.inbox, renamed, P.home])

        let snapshot = await recorder.waitForSnapshot { $0.suggestions.first?.bucketName == "Office" }
        XCTAssertNotNil(snapshot)
    }

    // MARK: Closing decides nothing (AC-8, AC-11, AC-12, AC-44, AC-47)

    func test_PL_AC8_AC47_closeWithUntouchedSuggestions_writesNothing_reopenListsThemAgain() async {
        // Given next-sprint planning listing Tax return and Renew passport;
        // When planning is closed without acting (the subscription ends) and then reopened;
        // Then no task, schedule or bar was written or ended, and the reopened planning lists both again.
        let graph = P.makeGraph(tasks: P.exampleTasks)
        let first = PlanningStreamRecorder(graph.interactor.planningUpdates(for: .planNextSprint))
        let before = await first.waitForSnapshot()
        first.cancel()
        try? await _Concurrency.Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(graph.tasks.calls, [])
        XCTAssertEqual(graph.tasks.storedTasks, P.exampleTasks)
        XCTAssertEqual(graph.sprints.replaceCalls, 0)
        XCTAssertEqual(graph.bars.endOnDataChangeCalls, 0)
        XCTAssertEqual(graph.bars.storedBars, [])

        let reopened = record(graph, .planNextSprint)
        let after = await reopened.waitForSnapshot()
        XCTAssertEqual(after?.suggestions, before?.suggestions)
        XCTAssertEqual(after?.suggestions.map(\.task.id), [P.taxReturn.id, P.renewPassport.id])
        XCTAssertEqual(after?.hasHandledSuggestions, false)
    }

    // MARK: The card's count (PL TSD 3; AC-32, AC-40, AC-41, AC-47)

    func test_PL_AC32_nextSprintSuggestions_matchesThePlanningList() {
        // Given the example set on the check day;
        // When the card's helper is called;
        // Then it returns the same suggestions as next-sprint planning: Tax return, Renew passport.
        let result = CoreInteractor.nextSprintSuggestions(tasks: P.exampleTasks, buckets: P.allBuckets,
                                                          schedule: P.inSprint1(evaluatedThrough: P.checkDay), today: P.checkDay)

        XCTAssertEqual(result, [
            PlacedTask(task: P.taxReturn, placement: .none, bucketName: "Work"),
            PlacedTask(task: P.renewPassport, placement: .none, bucketName: "Home"),
        ])
    }

    func test_PL_AC47_nextSprintSuggestions_untouchedStillCounted_onlyExplicitSkipRemoves() {
        // Given Tax return skipped for sprint 2 and Renew passport untouched (planning was closed);
        // When the card's helper is called;
        // Then only Renew passport counts.
        let tasks = [P.with(P.taxReturn, skipped: [P.s2Start]), P.renewPassport]

        let result = CoreInteractor.nextSprintSuggestions(tasks: tasks, buckets: P.allBuckets,
                                                          schedule: P.inSprint1(evaluatedThrough: P.checkDay), today: P.checkDay)

        XCTAssertEqual(result.map(\.task.id), [P.renewPassport.id])
    }

    func test_PL_AC40_nextSprintSuggestions_deadlineEditedIn_countRises() {
        // Given the example set (count 2);
        // When Clean garage gets a Soft deadline of Sun 20 Jan;
        // Then the count is 3.
        var edited = P.cleanGarage
        edited.deadline = .soft(P.sun20Jan)
        let tasks = P.exampleTasks.map { $0.id == edited.id ? edited : $0 }

        let result = CoreInteractor.nextSprintSuggestions(tasks: tasks, buckets: P.allBuckets,
                                                          schedule: P.inSprint1(evaluatedThrough: P.checkDay), today: P.checkDay)

        XCTAssertEqual(result.count, 3)
    }

    func test_PL_AC14_AC29_nextSprintSuggestions_noTasks_orNothingDue_empty() {
        // Given a fresh install (no task), or only tasks not due in the next sprint;
        // When the card's helper is called on day 1 of sprint 1 and on the check day;
        // Then it is empty (no planning card from planning's side).
        XCTAssertEqual(CoreInteractor.nextSprintSuggestions(tasks: [], buckets: [TasksFixtures.inbox],
                                                            schedule: P.inSprint1(evaluatedThrough: P.s1Start), today: P.s1Start), [])
        XCTAssertEqual(CoreInteractor.nextSprintSuggestions(tasks: [P.orderGlasses, P.returnParcel, P.draftReport], buckets: P.allBuckets,
                                                            schedule: P.inSprint1(evaluatedThrough: P.checkDay), today: P.checkDay), [])
    }

    func test_PL_AC41_nextSprintSuggestions_allHandled_zero() {
        // Given Tax return skipped and Renew passport accepted for sprint 2;
        // When the card's helper is called; Then the count is 0.
        let accepted = P.with(P.with(P.renewPassport, accepted: [P.s2Start]), membership: P.member(P.s2Start))

        XCTAssertEqual(CoreInteractor.nextSprintSuggestions(tasks: [P.with(P.taxReturn, skipped: [P.s2Start]), accepted], buckets: P.allBuckets,
                                                            schedule: P.inSprint1(evaluatedThrough: P.checkDay), today: P.checkDay), [])
    }

    func test_PL_nextSprintSuggestions_sprint2Day3_countsSprint3() {
        // Given sprint 2 on day 3, Tax return (due Wed 16 Jan, inside the current sprint) and a Firm task due Thu 31 Jan;
        // When the card's helper is called;
        // Then only the Thu 31 Jan task counts (the next sprint is sprint 3).
        let due31 = P.task(51, title: "Due 31 Jan", deadline: .firm(P.day(2030, 1, 31)))

        let result = CoreInteractor.nextSprintSuggestions(tasks: [P.taxReturn, due31], buckets: P.allBuckets,
                                                          schedule: P.inSprint2(evaluatedThrough: P.s2Day3), today: P.s2Day3)

        XCTAssertEqual(result.map(\.task.id), [due31.id])
    }
}
