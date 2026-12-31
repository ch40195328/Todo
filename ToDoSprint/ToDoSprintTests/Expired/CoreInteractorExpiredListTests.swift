import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+ExpiredList (EX TSD 5.5, 5.6, 5.7) and the BT task commands used from S-10, with fake
/// Managers. Today is Wed 9 Jan 2030, sprint 1 (30 Dec to 12 Jan) evaluated through today.
@MainActor
final class CoreInteractorExpiredListTests: XCTestCase {

    private typealias X = ExpiredFixtures
    private typealias F = TasksFixtures

    /// The first snapshot that satisfies `condition`, or nil after the timeout.
    private func snapshot(
        of recorder: StreamRecorder<ExpiredListSnapshot>,
        where condition: @escaping (ExpiredListSnapshot) -> Bool
    ) async -> ExpiredListSnapshot? {
        _ = await waitUntil { recorder.values.contains(where: condition) }
        return recorder.values.last(where: condition)
    }

    private func latest(_ recorder: StreamRecorder<ExpiredListSnapshot>) async -> ExpiredListSnapshot? {
        await recorder.waitForValues(1).last
    }

    private func undoBar(_ graph: ExpiredGraph) -> TransientBar? {
        graph.bars.storedBars.first { if case .undo = $0.kind { return true }; return false }
    }

    // MARK: What is listed (AC-1, AC-4, AC-6, AC-29, AC-31)

    func test_EX_AC1_AC6_AC29_snapshot_listsExpiredTasks_mostOverdueFirst_firmFirst_withBucketNameAndOverdueAge() async {
        // Given expired Renew insurance (Soft, 4 Jan, Work), Pay invoice (Soft, 7 Jan, Home, created first),
        // Submit expenses (Firm, 7 Jan, Work) and three tasks not in Expired;
        // When the Expired list is followed;
        // Then it lists Renew insurance (5 days), Submit expenses (Firm first on 7 Jan, 2 days), Pay invoice (2 days),
        // each with its original bucket's name and unchanged task fields.
        let graph = X.makeGraph(tasks: [X.payInvoice, X.callDentist, X.submitExpenses, X.waterPlants, X.renewInsurance, X.readBook])
        let recorder = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { recorder.cancel() }

        let value = await latest(recorder)

        XCTAssertEqual(value?.today, X.today)
        XCTAssertEqual(value?.items, [
            ExpiredTaskItem(task: X.renewInsurance, bucketName: "Work", overdue: .days(5)),
            ExpiredTaskItem(task: X.submitExpenses, bucketName: "Work", overdue: .days(2)),
            ExpiredTaskItem(task: X.payInvoice, bucketName: "Home", overdue: .days(2)),
        ])
    }

    func test_EX_AC2_AC3_AC4_snapshot_leavesOutSomedayDoneAndNotYetPassedTasks() async {
        // Given only tasks not in Expired: due today, due tomorrow, Someday, and one done after being in Expired;
        // When the list is followed; Then it is empty.
        var doneFromExpired = X.submitExpenses
        doneFromExpired.status = .done(on: X.today)
        let graph = X.makeGraph(tasks: [X.waterPlants, X.callDentist, X.readBook, doneFromExpired])
        let recorder = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { recorder.cancel() }

        let value = await latest(recorder)

        XCTAssertEqual(value?.items, [])
    }

    func test_EX_snapshot_dropsTasksWhoseBucketIsMissing() async {
        // Given an expired task whose bucket no longer exists (defensive, BT TSD 3);
        // Then it is not listed; the others are.
        let orphan = X.expired(30, title: "Orphan", deadline: .firm(X.mon7Jan),
                               bucket: Bucket(id: F.bucketID(99), name: "Gone", createdAt: Fixtures.utc(2029, 1, 1)))
        let graph = X.makeGraph(tasks: [orphan, X.submitExpenses])
        let recorder = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { recorder.cancel() }

        let value = await latest(recorder)

        XCTAssertEqual(value?.items.map(\.task.id), [X.submitExpenses.id])
    }

    func test_EX_AC29_snapshot_noLimit_200ExpiredTasks_allListedInOrder() async {
        // Given 200 expired tasks; Then all 200 are listed, oldest deadline first.
        let tasks = (0..<200).map { index in
            X.expired(100 + index, title: "task \(index)", deadline: .firm(Fixtures.day(2029, 6, 1).adding(days: index)),
                      createdAt: Fixtures.utc(2029, 5, 1, 0))
        }
        let graph = X.makeGraph(tasks: tasks.reversed())
        let recorder = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { recorder.cancel() }

        let value = await latest(recorder)

        XCTAssertEqual(value?.items.count, 200)
        XCTAssertEqual(value?.items.map(\.task.id), tasks.map(\.id))
    }

    func test_EX_AC31_expiredTask_isNotListedInItsOriginalBucket_butIsInExpired() async {
        // Given Work holds expired Submit expenses and open Call dentist;
        // When Work's bucket detail and the Expired list are followed;
        // Then Work lists only Call dentist and Expired lists Submit expenses (named "Work").
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.callDentist])
        let detail = StreamRecorder(graph.interactor.bucketDetailUpdates(for: F.work.id))
        let expired = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { detail.cancel(); expired.cancel() }

        let detailValue = await detail.waitForValues(1).last
        let expiredValue = await latest(expired)

        XCTAssertEqual(detailValue??.tasks.map(\.task.id), [X.callDentist.id])
        XCTAssertEqual(expiredValue?.items.map(\.task.id), [X.submitExpenses.id])
        XCTAssertEqual(expiredValue?.items.first?.bucketName, "Work")
    }

    // MARK: Changes while open (AC-34, AC-44, AC-51, AC-13)

    func test_EX_AC44_midnight_labelsAdvance_andANewlyExpiredTaskAppears() async {
        // Given Submit expenses is 2 days overdue and Call dentist is due Thu 10 Jan;
        // When the day becomes Fri 11 Jan and the evaluation writes Call dentist into Expired;
        // Then the list shows Submit expenses 4 days overdue, then Call dentist 1 day overdue, without resubscribing.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.callDentist])
        let recorder = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { recorder.cancel() }
        _ = await latest(recorder)
        let fri11Jan = Fixtures.day(2030, 1, 11)
        var dentistExpired = X.callDentist
        dentistExpired.expiredOn = X.tomorrow

        graph.passMidnight(to: fri11Jan)
        graph.tasks.setTasks([X.submitExpenses, dentistExpired])

        let value = await snapshot(of: recorder) { $0.today == fri11Jan && $0.items.count == 2 }
        XCTAssertEqual(value?.items, [
            ExpiredTaskItem(task: X.submitExpenses, bucketName: "Work", overdue: .days(4)),
            ExpiredTaskItem(task: dentistExpired, bucketName: "Work", overdue: .days(1)),
        ])
    }

    func test_EX_AC33_AC51_clockSetBack_taskStaysListed_overdueNotCounted() async {
        // Given Submit expenses (due Mon 7 Jan) is in Expired;
        // When the clock is set back so today becomes Sat 5 Jan;
        // Then it is still listed, with overdue .notCounted.
        let graph = X.makeGraph(tasks: [X.submitExpenses])
        let recorder = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { recorder.cancel() }
        _ = await latest(recorder)

        graph.days.setToday(Fixtures.day(2030, 1, 5))

        let value = await snapshot(of: recorder) { $0.today == Fixtures.day(2030, 1, 5) }
        XCTAssertEqual(value?.items, [ExpiredTaskItem(task: X.submitExpenses, bucketName: "Work", overdue: .notCounted)])
    }

    func test_EX_AC13_followingTheList_acrossDays_writesNothing() async {
        // Given expired tasks and the list followed;
        // When several days pass without the user acting;
        // Then no task is written by the list (nothing is extended, deleted, completed or moved on its own).
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.payInvoice])
        let recorder = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { recorder.cancel() }
        _ = await latest(recorder)

        graph.passMidnight(to: X.tomorrow)
        graph.passMidnight(to: Fixtures.day(2030, 1, 11))
        _ = await snapshot(of: recorder) { $0.today == Fixtures.day(2030, 1, 11) }

        XCTAssertEqual(graph.tasks.calls, [])
        XCTAssertEqual(Set(graph.tasks.storedTasks), [X.submitExpenses, X.payInvoice])
        XCTAssertEqual(graph.bars.storedBars, [])
    }

    func test_EX_AC34_lastExpiredTaskHandled_emitsAnEmptySnapshot() async {
        // Given only Submit expenses is in Expired and the list is followed;
        // When it is deleted;
        // Then an empty snapshot is emitted (S-10 pops).
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.callDentist])
        let recorder = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { recorder.cancel() }
        _ = await latest(recorder)

        try? await graph.interactor.deleteTask(X.submitExpenses.id)

        let value = await snapshot(of: recorder) { $0.items.isEmpty }
        XCTAssertNotNil(value, "no empty snapshot was emitted")
    }

    // MARK: Mark done from Expired (AC-28, AC-41, AC-14)

    func test_EX_AC28_markDone_leavesTheList_completedOutsideSprintToast_noDoneEntry() async throws {
        // Given Submit expenses and Pay invoice are in Expired;
        // When Submit expenses is marked done;
        // Then it is done today, keeps expiredOn (so undo restores it into Expired), is not in a sprint,
        // leaves the list, and one "Marked done" undo toast holds the task as it was.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.payInvoice])
        let recorder = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { recorder.cancel() }
        _ = await latest(recorder)

        try await graph.interactor.markDone(X.submitExpenses.id)

        let stored = graph.tasks.storedTask(X.submitExpenses.id)
        XCTAssertEqual(stored?.status, .done(on: X.today))
        XCTAssertEqual(stored?.expiredOn, X.mon7Jan)
        XCTAssertNil(stored?.sprintMembership)
        XCTAssertEqual(graph.bars.storedKinds, [.undo(.completedOutsideSprint(before: X.submitExpenses))])
        let value = await snapshot(of: recorder) { $0.items.count == 1 }
        XCTAssertEqual(value?.items.map(\.task.id), [X.payInvoice.id])
    }

    func test_EX_AC28_markedDoneExpiredTask_hasNoDoneEntryInMySprint() async throws {
        // Given Submit expenses is in Expired; When it is marked done;
        // Then the My Sprint snapshot lists it nowhere (no Done entry).
        let graph = X.makeGraph(tasks: [X.submitExpenses])

        try await graph.interactor.markDone(X.submitExpenses.id)

        let recorder = StreamRecorder(graph.interactor.mySprintUpdates())
        defer { recorder.cancel() }
        let value = await recorder.waitForValues(1).last
        let listed = (value?.thisSprintTasks ?? []) + (value?.nextSprintTasks ?? []) + (value?.doneTasks ?? [])
        XCTAssertNotNil(value)
        XCTAssertFalse(listed.contains { $0.task.id == X.submitExpenses.id })
    }

    func test_EX_AC41_undoMarkDone_backInExpired_notDone_unchanged() async throws {
        // Given Submit expenses was marked done from Expired;
        // When its "Marked done" toast is undone;
        // Then the stored task equals the original (open, in Expired) and the list shows it again.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.payInvoice])
        try await graph.interactor.markDone(X.submitExpenses.id)
        guard let bar = undoBar(graph) else { return XCTFail("no undo toast") }

        try await graph.interactor.undo(bar.id)

        XCTAssertEqual(graph.tasks.storedTask(X.submitExpenses.id), X.submitExpenses)
        let recorder = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { recorder.cancel() }
        let value = await snapshot(of: recorder) { $0.items.count == 2 }
        XCTAssertEqual(value?.items.map(\.task.id), [X.submitExpenses.id, X.payInvoice.id])
    }

    func test_EX_AC28_afterTheToastHasGone_theDoneTaskCannotBeUndone() async throws {
        // Given Submit expenses was marked done and its toast has ended;
        // When undo is called with that toast's id;
        // Then it throws UndoError.noLongerAvailable and the task stays done.
        let graph = X.makeGraph(tasks: [X.submitExpenses])
        try await graph.interactor.markDone(X.submitExpenses.id)
        guard let bar = undoBar(graph) else { return XCTFail("no undo toast") }
        await graph.bars.dismiss([bar.id])

        await assertThrowsForExpired(UndoError.noLongerAvailable) {
            try await graph.interactor.undo(bar.id)
        }
        XCTAssertEqual(graph.tasks.storedTask(X.submitExpenses.id)?.status, .done(on: X.today))
    }

    // MARK: Delete from Expired (AC-11, AC-12, AC-14)

    func test_EX_AC11_delete_removedAtOnce_undoToastHoldsTheExpiredTask() async throws {
        // Given Submit expenses and Pay invoice are in Expired;
        // When Submit expenses is deleted (no question is part of the call);
        // Then it is gone from the store and the list, and one "Deleted" undo toast holds the expired task.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.payInvoice])
        let recorder = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { recorder.cancel() }
        _ = await latest(recorder)

        try await graph.interactor.deleteTask(X.submitExpenses.id)

        XCTAssertNil(graph.tasks.storedTask(X.submitExpenses.id))
        XCTAssertEqual(graph.bars.storedKinds, [.undo(.deletedTask(X.submitExpenses))])
        let value = await snapshot(of: recorder) { $0.items.count == 1 }
        XCTAssertEqual(value?.items.map(\.task.id), [X.payInvoice.id])
    }

    func test_EX_AC12_undoDelete_restoresTheExpiredTaskExactly_backInExpired() async throws {
        // Given Submit expenses was deleted from Expired;
        // When its toast is undone;
        // Then the stored task is exactly the original (expiredOn, deadline, bucket, createdAt) and it is
        // listed in Expired again in its place.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.payInvoice, X.renewInsurance])
        try await graph.interactor.deleteTask(X.submitExpenses.id)
        guard let bar = undoBar(graph) else { return XCTFail("no undo toast") }

        try await graph.interactor.undo(bar.id)

        XCTAssertEqual(graph.tasks.storedTask(X.submitExpenses.id), X.submitExpenses)
        XCTAssertFalse(graph.bars.storedBars.contains { $0.id == bar.id })
        let recorder = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { recorder.cancel() }
        let value = await snapshot(of: recorder) { $0.items.count == 3 }
        XCTAssertEqual(value?.items.map(\.task.id), [X.renewInsurance.id, X.submitExpenses.id, X.payInvoice.id])
        XCTAssertEqual(value?.items.dropFirst().first?.overdue, .days(2))
    }

    func test_EX_AC14_markDoneAndDelete_writeOnlyThatTask() async throws {
        // Given three expired tasks;
        // When one is marked done and another deleted;
        // Then the only user writes are those two, and the third task is untouched.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.payInvoice, X.renewInsurance])

        try await graph.interactor.markDone(X.submitExpenses.id)
        try await graph.interactor.deleteTask(X.payInvoice.id)

        XCTAssertEqual(graph.tasks.userWriteCalls, [.update(X.submitExpenses.id), .delete([X.payInvoice.id])])
        XCTAssertEqual(graph.tasks.storedTask(X.renewInsurance.id), X.renewInsurance)
    }

    func test_EX_AC20_deleteFails_taskStaysInExpired_noToast() async {
        // Given the delete write fails; When an expired task is deleted;
        // Then PersistenceError.saveFailed is thrown, the task is still stored unchanged, and no toast shows.
        let graph = X.makeGraph(tasks: [X.submitExpenses])
        graph.tasks.failDelete(with: .saveFailed)

        await assertThrowsForExpired(PersistenceError.saveFailed) {
            try await graph.interactor.deleteTask(X.submitExpenses.id)
        }

        XCTAssertEqual(graph.tasks.storedTasks, [X.submitExpenses])
        XCTAssertEqual(graph.bars.storedBars, [])
    }

    func test_EX_AC20_markDoneFails_taskStaysInExpired_noToast() async {
        // Given the update write fails; When an expired task is marked done;
        // Then PersistenceError.saveFailed is thrown, the task is unchanged and in Expired, and no toast shows.
        let graph = X.makeGraph(tasks: [X.submitExpenses])
        graph.tasks.failUpdate(with: .saveFailed)

        await assertThrowsForExpired(PersistenceError.saveFailed) {
            try await graph.interactor.markDone(X.submitExpenses.id)
        }

        XCTAssertEqual(graph.tasks.storedTasks, [X.submitExpenses])
        XCTAssertEqual(graph.bars.storedBars, [])
    }

    // MARK: Toast timing (AC-43)

    func test_EX_AC43_withAssistiveTechnology_deleteAndDoneToasts_haveNoTimeout_andEndOnDataChange() async throws {
        // Given VoiceOver or Switch Control is running;
        // When an expired task is marked done and another deleted;
        // Then both undo toasts have no timeout and end on the next data change.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.payInvoice], assistiveTechnologyRunning: true)

        try await graph.interactor.markDone(X.submitExpenses.id)
        guard let doneBar = undoBar(graph) else { return XCTFail("no done toast") }
        XCTAssertEqual(graph.bars.window(of: doneBar.id), TransientBarWindow(timeout: nil, endsOnDataChange: true))

        try await graph.interactor.deleteTask(X.payInvoice.id)
        guard let deleteBar = graph.bars.bar(matching: .undo(.deletedTask(X.payInvoice))) else {
            return XCTFail("no delete toast")
        }
        XCTAssertEqual(graph.bars.window(of: deleteBar.id), TransientBarWindow(timeout: nil, endsOnDataChange: true))
    }

    func test_EX_AC43_withoutAssistiveTechnology_toastsLastSixSeconds() async throws {
        // Given no assistive technology; When an expired task is deleted;
        // Then the undo toast lasts 6 seconds and does not end on a later data change.
        let graph = X.makeGraph(tasks: [X.submitExpenses])

        try await graph.interactor.deleteTask(X.submitExpenses.id)

        guard let bar = undoBar(graph) else { return XCTFail("no toast") }
        XCTAssertEqual(graph.bars.window(of: bar.id), TransientBarWindow(timeout: .seconds(6), endsOnDataChange: false))
    }
}
