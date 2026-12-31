import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+Extend (EX TSD 5.4; EX 3.6) with fake Managers. Today is Wed 9 Jan 2030; sprint 1 runs
/// Sun 30 Dec to Sat 12 Jan and is evaluated through today. "+1 day" (Thu 10 Jan) is inside the sprint,
/// "+1 week" (Wed 16 Jan) is after it.
@MainActor
final class CoreInteractorExtendTests: XCTestCase {

    private typealias X = ExpiredFixtures
    private typealias F = TasksFixtures

    private func extended(_ task: ToDoSprint.Task, to deadline: Deadline, ignoredDays: Set<CalendarDay>? = nil) -> ToDoSprint.Task {
        var result = task
        result.deadline = deadline
        result.expiredOn = nil
        if let ignoredDays { result.ignoredSprintOfferDays = ignoredDays }
        return result
    }

    // MARK: The write (AC-9, AC-14, AC-26, AC-27, AC-37)

    func test_EX_AC9_AC37_extendPlusOneWeek_backInItsBucket_newDeadline_notInASprint_oneWrite() async throws {
        // Given Submit expenses (Firm, due Mon 7 Jan, Work) is in Expired;
        // When it is extended "+1 week" keeping Firm;
        // Then the one stored write gives Firm Wed 16 Jan, expiredOn nil, no membership, same title, effort and bucket.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.payInvoice])

        try await graph.interactor.extend(X.submitExpenses.id, with: .dated(.firm, .plusOneWeek))

        XCTAssertEqual(graph.tasks.storedTask(X.submitExpenses.id), extended(X.submitExpenses, to: .firm(X.wed16Jan)))
        XCTAssertEqual(graph.tasks.userWriteCalls, [.update(X.submitExpenses.id)])
        XCTAssertEqual(graph.tasks.storedTask(X.payInvoice.id), X.payInvoice)
    }

    func test_EX_AC9_extendedTask_leavesExpired_andIsListedInItsBucket() async throws {
        // Given Submit expenses is in Expired;
        // When it is extended to Fri 18 Jan;
        // Then the Expired list no longer has it and Work's bucket detail lists it, placed in no sprint.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.payInvoice])

        try await graph.interactor.extend(X.submitExpenses.id, with: .dated(.firm, .chosen(X.fri18Jan)))

        let expired = StreamRecorder(graph.interactor.expiredListUpdates())
        let detail = StreamRecorder(graph.interactor.bucketDetailUpdates(for: F.work.id))
        defer { expired.cancel(); detail.cancel() }
        let expiredValue = await expired.waitForValues(1).last
        let detailValue = await detail.waitForValues(1).last
        XCTAssertEqual(expiredValue?.items.map(\.task.id), [X.payInvoice.id])
        XCTAssertEqual(detailValue??.tasks.map(\.task.id), [X.submitExpenses.id])
        XCTAssertEqual(detailValue??.tasks.first?.placement, SprintPlacement.none)
    }

    func test_EX_AC26_extendSomeday_backInBucketWithNoDeadline_confirmationNoDeadline() async throws {
        // Given Submit expenses is in Expired;
        // When it is extended "Save as Someday";
        // Then it is stored Someday with expiredOn nil in Work, and one O-6 bar says Work, no deadline.
        let graph = X.makeGraph(tasks: [X.submitExpenses])

        try await graph.interactor.extend(X.submitExpenses.id, with: .someday)

        XCTAssertEqual(graph.tasks.storedTask(X.submitExpenses.id), extended(X.submitExpenses, to: .someday))
        XCTAssertEqual(graph.bars.storedKinds, [.extendConfirmation(bucketName: "Work", deadline: .someday)])
    }

    func test_EX_AC27_extendWithTypeChange_savesTheNewTypeWithTheNewDate() async throws {
        // Given Pay invoice (Soft, Home) is in Expired;
        // When it is extended "+1 week" as Firm;
        // Then it is stored Firm Wed 16 Jan in Home.
        let graph = X.makeGraph(tasks: [X.payInvoice])

        try await graph.interactor.extend(X.payInvoice.id, with: .dated(.firm, .plusOneWeek))

        XCTAssertEqual(graph.tasks.storedTask(X.payInvoice.id), extended(X.payInvoice, to: .firm(X.wed16Jan)))
    }

    // MARK: Exactly one bar (AC-46; O-2 or O-6, never both)

    func test_EX_AC46_extendAfterTheSprint_showsOnlyTheConfirmation() async throws {
        // Given Submit expenses is in Expired; When extended "+1 week" (Wed 16 Jan, after the sprint's last day);
        // Then exactly one bar shows: O-6 "Back in Work" with Firm Wed 16 Jan; no offer, nothing recorded.
        let graph = X.makeGraph(tasks: [X.submitExpenses])

        try await graph.interactor.extend(X.submitExpenses.id, with: .dated(.firm, .plusOneWeek))

        XCTAssertEqual(graph.bars.storedKinds, [.extendConfirmation(bucketName: "Work", deadline: .firm(X.wed16Jan))])
        XCTAssertEqual(graph.tasks.storedTask(X.submitExpenses.id)?.ignoredSprintOfferDays, [])
    }

    func test_EX_AC46_extendIntoTheCurrentSprint_showsOnlyTheOfferExtendForm_andRecordsTheDay() async throws {
        // Given Submit expenses is in Expired; When extended "+1 day" (Thu 10 Jan, inside sprint 1);
        // Then exactly one bar shows: the O-2 offer with context .extend("Work") for Thu 10 Jan, no confirmation;
        // and Thu 10 Jan is recorded in the offer memory in the same single write.
        let graph = X.makeGraph(tasks: [X.submitExpenses])

        try await graph.interactor.extend(X.submitExpenses.id, with: .dated(.firm, .plusOneDay))

        XCTAssertEqual(graph.bars.storedKinds, [
            .sprintOffer(taskID: X.submitExpenses.id, deadlineDay: X.tomorrow, context: .extend(bucketName: "Work")),
        ])
        XCTAssertEqual(graph.tasks.storedTask(X.submitExpenses.id),
                       extended(X.submitExpenses, to: .firm(X.tomorrow), ignoredDays: [X.tomorrow]))
        XCTAssertEqual(graph.tasks.userWriteCalls, [.update(X.submitExpenses.id)])
    }

    func test_EX_AC46_extendToToday_andToTheSprintsLastDay_areInsideTheSprint_offer() async throws {
        // Given two expired tasks; When one is extended to today (Wed 9 Jan) and the other to Sat 12 Jan;
        // Then each shows the offer for its day (today and the last day count as inside).
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.payInvoice])

        try await graph.interactor.extend(X.submitExpenses.id, with: .dated(.firm, .chosen(X.today)))
        try await graph.interactor.extend(X.payInvoice.id, with: .dated(.soft, .chosen(X.sprintLastDay)))

        XCTAssertEqual(graph.bars.storedKinds, [
            .sprintOffer(taskID: X.payInvoice.id, deadlineDay: X.sprintLastDay, context: .extend(bucketName: "Home")),
        ], "the second extension is a data change, so it ends the first offer; only its own offer shows")
        XCTAssertEqual(graph.tasks.storedTask(X.submitExpenses.id)?.ignoredSprintOfferDays, [X.today])
        XCTAssertEqual(graph.tasks.storedTask(X.payInvoice.id)?.ignoredSprintOfferDays, [X.sprintLastDay])
    }

    func test_EX_AC46_extendToAnIgnoredDay_noOffer_confirmationInstead() async throws {
        // Given Submit expenses is in Expired and Thu 10 Jan was offered before and ignored;
        // When extended "+1 day" (Thu 10 Jan);
        // Then no offer is shown again; the O-6 confirmation shows instead.
        let remembered = X.expired(1, title: "Submit expenses", effort: 2, deadline: .firm(X.mon7Jan), bucket: F.work,
                                   createdAt: Fixtures.utc(2030, 1, 2, 10), ignoredSprintOfferDays: [X.tomorrow])
        let graph = X.makeGraph(tasks: [remembered])

        try await graph.interactor.extend(remembered.id, with: .dated(.firm, .plusOneDay))

        XCTAssertEqual(graph.bars.storedKinds, [.extendConfirmation(bucketName: "Work", deadline: .firm(X.tomorrow))])
    }

    func test_EX_AC46_extendSomeday_neverOffers() async throws {
        // Given an expired task; When saved as Someday; Then no offer, only the confirmation.
        let graph = X.makeGraph(tasks: [X.payInvoice])

        try await graph.interactor.extend(X.payInvoice.id, with: .someday)

        XCTAssertEqual(graph.bars.storedKinds, [.extendConfirmation(bucketName: "Home", deadline: .someday)])
    }

    func test_EX_AC9_extend_neverPutsTheTaskInASprint_evenWhenOffered() async throws {
        // Given an expired task; When extended into the current sprint (offer shown, not accepted);
        // Then the task has no sprint membership.
        let graph = X.makeGraph(tasks: [X.submitExpenses])

        try await graph.interactor.extend(X.submitExpenses.id, with: .dated(.firm, .plusOneDay))

        XCTAssertNil(graph.tasks.storedTask(X.submitExpenses.id)?.sprintMembership)
    }

    func test_EX_AC46_acceptingTheExtendOffer_pullsTheTaskIntoThisSprint() async throws {
        // Given an expired task extended "+1 day" with the offer showing;
        // When the offer is accepted; Then the task joins sprint 1 (carried 0) and the day leaves the offer memory.
        let graph = X.makeGraph(tasks: [X.submitExpenses])
        try await graph.interactor.extend(X.submitExpenses.id, with: .dated(.firm, .plusOneDay))
        guard let offer = graph.bars.storedBars.first else { return XCTFail("no offer") }

        try await graph.interactor.acceptSprintOffer(offer.id)

        let stored = graph.tasks.storedTask(X.submitExpenses.id)
        XCTAssertEqual(stored?.sprintMembership, SprintMembership(sprintStart: Fixtures.sprintOneStart, carriedCount: 0))
        XCTAssertEqual(stored?.ignoredSprintOfferDays, [])
        XCTAssertNil(stored?.expiredOn)
    }

    // MARK: Rejected before any write (AC-10, EX TSD 5.4 step 3)

    func test_EX_AC10_extendToAPastDate_throwsDateInPast_noWrite_noBar() async {
        // Given Submit expenses is in Expired; When extended to Tue 8 Jan (yesterday);
        // Then ExtendError.dateInPast is thrown, nothing is written and no bar shows.
        let graph = X.makeGraph(tasks: [X.submitExpenses])

        await assertThrowsForExpired(ExtendError.dateInPast) {
            try await graph.interactor.extend(X.submitExpenses.id, with: .dated(.firm, .chosen(X.yesterday)))
        }

        XCTAssertEqual(graph.tasks.userWriteCalls, [])
        XCTAssertEqual(graph.tasks.storedTasks, [X.submitExpenses])
        XCTAssertEqual(graph.bars.storedBars, [])
    }

    func test_EX_extendATaskThatIsNotExpired_throwsNotExpired_noWrite_noBar() async {
        // Given Call dentist is open and not expired, and Submit expenses was marked done from Expired;
        // When either is extended; Then ExtendError.notExpired is thrown and nothing is written.
        var doneFromExpired = X.submitExpenses
        doneFromExpired.status = .done(on: X.today)
        let graph = X.makeGraph(tasks: [X.callDentist, doneFromExpired])

        await assertThrowsForExpired(ExtendError.notExpired) {
            try await graph.interactor.extend(X.callDentist.id, with: .dated(.firm, .plusOneWeek))
        }
        await assertThrowsForExpired(ExtendError.notExpired) {
            try await graph.interactor.extend(doneFromExpired.id, with: .someday)
        }

        XCTAssertEqual(graph.tasks.userWriteCalls, [])
        XCTAssertEqual(graph.tasks.storedTasks, [X.callDentist, doneFromExpired])
        XCTAssertEqual(graph.bars.storedBars, [])
    }

    func test_EX_extendAMissingTask_throwsTaskNotFound_noWrite() async {
        // Given no task with that id (deleted elsewhere); Then TaskActionError.taskNotFound, nothing written.
        let graph = X.makeGraph(tasks: [X.payInvoice])

        await assertThrowsForExpired(TaskActionError.taskNotFound) {
            try await graph.interactor.extend(X.submitExpenses.id, with: .dated(.firm, .plusOneDay))
        }

        XCTAssertEqual(graph.tasks.userWriteCalls, [])
        XCTAssertEqual(graph.bars.storedBars, [])
    }

    func test_EX_AC20_extendWriteFails_throwsPersistenceError_taskUnchangedInExpired_noBar() async {
        // Given the task write fails; When an expired task is extended "+1 week";
        // Then PersistenceError.saveFailed is thrown, the task is still in Expired unchanged and no bar shows.
        let graph = X.makeGraph(tasks: [X.submitExpenses])
        graph.tasks.failUpdate(with: .saveFailed)

        await assertThrowsForExpired(PersistenceError.saveFailed) {
            try await graph.interactor.extend(X.submitExpenses.id, with: .dated(.firm, .plusOneWeek))
        }

        XCTAssertEqual(graph.tasks.storedTasks, [X.submitExpenses])
        XCTAssertEqual(graph.bars.storedBars, [])
    }

    // MARK: Data change (AC-47; EX TSD 5.2)

    func test_EX_AC47_withAssistiveTechnology_extendIsADataChange_endsHeldUndoToasts() async throws {
        // Given VoiceOver is running and Pay invoice's "Deleted" toast is held open;
        // When Submit expenses is extended "+1 week";
        // Then the held toast ends and only the O-6 confirmation is left.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.payInvoice], assistiveTechnologyRunning: true)
        try await graph.interactor.deleteTask(X.payInvoice.id)
        XCTAssertEqual(graph.bars.storedBars.count, 1)

        try await graph.interactor.extend(X.submitExpenses.id, with: .dated(.firm, .plusOneWeek))

        XCTAssertEqual(graph.bars.storedKinds, [.extendConfirmation(bucketName: "Work", deadline: .firm(X.wed16Jan))])
    }

    func test_EX_AC47_withoutAssistiveTechnology_extendDoesNotEndAnEarlierUndoToast() async throws {
        // Given no assistive technology and Pay invoice's "Deleted" toast showing;
        // When Submit expenses is extended; Then that toast stays, followed by the confirmation.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.payInvoice])
        try await graph.interactor.deleteTask(X.payInvoice.id)

        try await graph.interactor.extend(X.submitExpenses.id, with: .dated(.firm, .plusOneWeek))

        XCTAssertEqual(graph.bars.storedKinds, [
            .undo(.deletedTask(X.payInvoice)),
            .extendConfirmation(bucketName: "Work", deadline: .firm(X.wed16Jan)),
        ])
    }

    // MARK: extendUpdates (AC-25, AC-37; EX TSD 5.4)

    func test_EX_AC25_AC37_extendSnapshot_quickDaysFromToday_earliestToday_noSuggestedDate() async {
        // Given Submit expenses (Firm, due Mon 7 Jan, Work) is in Expired;
        // When S-11 follows it;
        // Then the snapshot names the task, starts on Firm, shows the expired day, Work, +1 day Thu 10 Jan,
        // +1 week Wed 16 Jan and earliest day today (and carries no suggested date at all).
        let graph = X.makeGraph(tasks: [X.submitExpenses])
        let recorder = StreamRecorder(graph.interactor.extendUpdates(for: X.submitExpenses.id))
        defer { recorder.cancel() }

        let value = await recorder.waitForValues(1).last

        XCTAssertEqual(value, .some(ExtendSnapshot(
            today: X.today,
            taskID: X.submitExpenses.id,
            title: "Submit expenses",
            currentKind: .firm,
            expiredDeadlineDay: X.mon7Jan,
            bucketName: "Work",
            quickDays: ExtendQuickDays(plusOneDay: X.tomorrow, plusOneWeek: X.wed16Jan),
            earliestDay: X.today
        )))
    }

    func test_EX_AC27_extendSnapshot_softTaskStartsOnSoft() async {
        // Given Pay invoice (Soft, Home) is in Expired; Then the snapshot's current kind is Soft and bucket Home.
        let graph = X.makeGraph(tasks: [X.payInvoice])
        let recorder = StreamRecorder(graph.interactor.extendUpdates(for: X.payInvoice.id))
        defer { recorder.cancel() }

        let value = await recorder.waitForValues(1).last

        XCTAssertEqual(value??.currentKind, .soft)
        XCTAssertEqual(value??.bucketName, "Home")
    }

    func test_EX_extendSnapshot_nilAfterASuccessfulExtension() async throws {
        // Given S-11 follows Submit expenses; When it is extended "+1 week";
        // Then the stream emits nil (no longer in Expired), which closes S-11.
        let graph = X.makeGraph(tasks: [X.submitExpenses])
        let recorder = StreamRecorder(graph.interactor.extendUpdates(for: X.submitExpenses.id))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await graph.interactor.extend(X.submitExpenses.id, with: .dated(.firm, .plusOneWeek))

        _ = await waitUntil { recorder.values.last == .some(nil) }
        XCTAssertEqual(recorder.values.last, .some(nil))
    }

    func test_EX_extendSnapshot_nilWhenTheTaskIsGone_orNotInExpired() async throws {
        // Given S-11 follows Submit expenses, and another S-11 follows Call dentist (not expired);
        // When Submit expenses is deleted elsewhere;
        // Then the first stream emits nil; the second emits nil from the start.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.callDentist])
        let first = StreamRecorder(graph.interactor.extendUpdates(for: X.submitExpenses.id))
        let second = StreamRecorder(graph.interactor.extendUpdates(for: X.callDentist.id))
        defer { first.cancel(); second.cancel() }
        _ = await first.waitForValues(1)

        try await graph.interactor.deleteTask(X.submitExpenses.id)

        _ = await waitUntil { first.values.last == .some(nil) }
        XCTAssertEqual(first.values.last, .some(nil))
        let secondValue = await second.waitForValues(1).last
        XCTAssertEqual(secondValue, .some(nil))
    }

    func test_EX_AC37_extendSnapshot_atMidnight_recomputesQuickDaysAndEarliestDay() async {
        // Given S-11 follows Submit expenses on Wed 9 Jan;
        // When the day becomes Thu 10 Jan;
        // Then a new snapshot has +1 day Fri 11 Jan, +1 week Thu 17 Jan, earliest day Thu 10 Jan.
        let graph = X.makeGraph(tasks: [X.submitExpenses])
        let recorder = StreamRecorder(graph.interactor.extendUpdates(for: X.submitExpenses.id))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        graph.passMidnight(to: X.tomorrow)

        _ = await waitUntil { recorder.values.last??.today == X.tomorrow }
        let value = recorder.values.last ?? nil
        XCTAssertEqual(value?.quickDays, ExtendQuickDays(plusOneDay: Fixtures.day(2030, 1, 11), plusOneWeek: Fixtures.day(2030, 1, 17)))
        XCTAssertEqual(value?.earliestDay, X.tomorrow)
    }

    func test_EX_AC37_extendAfterMidnight_countsFromTheNewToday() async throws {
        // Given the day became Thu 10 Jan while S-11 was open;
        // When "+1 day" is applied; Then the new deadline is Fri 11 Jan (from the new today).
        let graph = X.makeGraph(tasks: [X.submitExpenses], schedule: Fixtures.scheduleSprintOne(evaluatedThrough: X.tomorrow))
        graph.passMidnight(to: X.tomorrow)

        try await graph.interactor.extend(X.submitExpenses.id, with: .dated(.firm, .plusOneDay))

        XCTAssertEqual(graph.tasks.storedTask(X.submitExpenses.id)?.deadline, .firm(Fixtures.day(2030, 1, 11)))
    }
}
