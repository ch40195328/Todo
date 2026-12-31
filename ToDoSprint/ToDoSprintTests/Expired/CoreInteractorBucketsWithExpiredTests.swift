import Foundation
import XCTest
@testable import ToDoSprint

/// Expired tasks in My Buckets (S-07 count, EX AC-16, AC-24, AC-34) and in bucket deletion (EX AC-32,
/// AC-42, AC-50; BT TSD 5.3, 5.5, 6.9), through CoreInteractor with fake Managers. Today is Wed 9 Jan 2030.
@MainActor
final class CoreInteractorBucketsWithExpiredTests: XCTestCase {

    private typealias X = ExpiredFixtures
    private typealias F = TasksFixtures

    private func latest(_ recorder: StreamRecorder<BucketListSnapshot>) async -> BucketListSnapshot? {
        await recorder.waitForValues(1).last
    }

    private func undoBars(_ graph: ExpiredGraph) -> [TransientBar] {
        graph.bars.storedBars.filter { if case .undo = $0.kind { return true }; return false }
    }

    // MARK: The S-07 count (AC-16, AC-24, AC-34, AC-44)

    func test_EX_AC24_bucketList_expiredTaskCount_countsTasksInExpired_andBucketCountsLeaveThemOut() async {
        // Given Work holds expired Submit expenses and Renew insurance and open Call dentist; Home holds
        // expired Pay invoice and open Water plants and Read book;
        // When My Buckets is followed;
        // Then expiredTaskCount is 3, Work counts 1 open task and Home 2 (expired tasks are not counted twice).
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.renewInsurance, X.callDentist, X.payInvoice, X.waterPlants, X.readBook])
        let recorder = StreamRecorder(graph.interactor.bucketListUpdates())
        defer { recorder.cancel() }

        let value = await latest(recorder)

        XCTAssertEqual(value?.expiredTaskCount, 3)
        XCTAssertEqual(value?.buckets.map(\.bucket.id), [F.inbox.id, F.work.id, F.home.id])
        XCTAssertEqual(value?.buckets.map(\.openTaskCount), [0, 1, 2])
    }

    func test_EX_AC16_noExpiredTasks_countIsZero() async {
        // Given no task is in Expired (one is done after being in Expired); Then expiredTaskCount is 0.
        var doneFromExpired = X.submitExpenses
        doneFromExpired.status = .done(on: X.today)
        let graph = X.makeGraph(tasks: [X.callDentist, X.waterPlants, doneFromExpired])
        let recorder = StreamRecorder(graph.interactor.bucketListUpdates())
        defer { recorder.cancel() }

        let value = await latest(recorder)

        XCTAssertEqual(value?.expiredTaskCount, 0)
    }

    func test_EX_AC34_lastExpiredTaskHandled_countDropsToZero_andUndoBringsItBack() async throws {
        // Given only Submit expenses is in Expired and My Buckets is followed;
        // When it is deleted, then the deletion is undone;
        // Then the count goes 1, 0, then 1 again.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.callDentist])
        let recorder = StreamRecorder(graph.interactor.bucketListUpdates())
        defer { recorder.cancel() }
        _ = await latest(recorder)

        try await graph.interactor.deleteTask(X.submitExpenses.id)
        _ = await waitUntil { recorder.values.last?.expiredTaskCount == 0 }
        XCTAssertEqual(recorder.values.last?.expiredTaskCount, 0)

        guard let bar = undoBars(graph).first else { return XCTFail("no undo toast") }
        try await graph.interactor.undo(bar.id)
        _ = await waitUntil { recorder.values.last?.expiredTaskCount == 1 }
        XCTAssertEqual(recorder.values.last?.expiredTaskCount, 1)
    }

    func test_EX_AC24_AC44_countUpdates_whenATaskMovesIntoExpiredWhileOpen() async {
        // Given My Buckets is followed with no task in Expired;
        // When the evaluation writes Call dentist into Expired (midnight);
        // Then the count becomes 1 and Work's open count drops to 0.
        let graph = X.makeGraph(tasks: [X.callDentist])
        let recorder = StreamRecorder(graph.interactor.bucketListUpdates())
        defer { recorder.cancel() }
        _ = await latest(recorder)
        var dentistExpired = X.callDentist
        dentistExpired.expiredOn = X.tomorrow

        graph.passMidnight(to: Fixtures.day(2030, 1, 11))
        graph.tasks.setTasks([dentistExpired])

        _ = await waitUntil { recorder.values.last?.expiredTaskCount == 1 }
        XCTAssertEqual(recorder.values.last?.expiredTaskCount, 1)
        XCTAssertEqual(recorder.values.last?.buckets.first { $0.bucket.id == F.work.id }?.openTaskCount, 0)
    }

    // MARK: Deletion summary and bucket deletion (AC-32, AC-42, AC-50)

    func test_EX_AC32_deletionSummary_countsTheBucketsExpiredTasks() async throws {
        // Given Work holds expired Submit expenses and Renew insurance and open Call dentist;
        // When the deletion summary for Work is read;
        // Then open 1, expired 2, so 3 tasks will be deleted.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.renewInsurance, X.callDentist, X.payInvoice])

        let summary = try await graph.interactor.deletionSummary(for: F.work.id)

        XCTAssertEqual(summary.bucketName, "Work")
        XCTAssertEqual(summary.openTaskCount, 1)
        XCTAssertEqual(summary.expiredTaskCount, 2)
        XCTAssertEqual(summary.deletedTaskCount, 3)
    }

    func test_EX_AC32_deleteBucket_deletesItsExpiredTasks_othersStay() async throws {
        // Given Work holds expired and open tasks and Home holds expired Pay invoice;
        // When Work is deleted;
        // Then Work's tasks (expired too) are gone, Pay invoice stays in Expired, and the Expired list shows only it.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.renewInsurance, X.callDentist, X.payInvoice])

        try await graph.interactor.deleteBucket(F.work.id)

        XCTAssertEqual(graph.tasks.storedTasks, [X.payInvoice])
        let recorder = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { recorder.cancel() }
        let value = await recorder.waitForValues(1).last
        XCTAssertEqual(value?.items.map(\.task.id), [X.payInvoice.id])
    }

    func test_EX_AC42_undoBucketDeletion_restoresTheBucket_andItsExpiredTasksBackInExpired() async throws {
        // Given Work (expired Submit expenses and Renew insurance, open Call dentist) was deleted;
        // When the bucket deletion is undone;
        // Then Work is back, its tasks are stored exactly as before (expiredOn kept) and Expired lists them again.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.renewInsurance, X.callDentist])
        try await graph.interactor.deleteBucket(F.work.id)
        guard let bar = undoBars(graph).first else { return XCTFail("no bucket undo toast") }

        try await graph.interactor.undo(bar.id)

        XCTAssertTrue(graph.buckets.storedBuckets.contains(F.work))
        XCTAssertEqual(Set(graph.tasks.storedTasks), [X.submitExpenses, X.renewInsurance, X.callDentist])
        let recorder = StreamRecorder(graph.interactor.expiredListUpdates())
        defer { recorder.cancel() }
        let value = await recorder.waitForValues(1).last
        XCTAssertEqual(value?.items.map(\.task.id), [X.renewInsurance.id, X.submitExpenses.id])
    }

    func test_EX_AC50_deleteBucket_endsThePendingToastsOfItsExpiredTasks_onlyTheBucketToastRemains() async throws {
        // Given Submit expenses (Work) was deleted and Renew insurance (Work) was marked done from Expired,
        // and Pay invoice (Home) was deleted, all toasts still showing;
        // When Work is deleted;
        // Then the two Work task toasts end, Pay invoice's toast stays, and Work's own deletion toast is shown.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.renewInsurance, X.payInvoice, X.callDentist])
        try await graph.interactor.deleteTask(X.submitExpenses.id)
        try await graph.interactor.markDone(X.renewInsurance.id)
        try await graph.interactor.deleteTask(X.payInvoice.id)
        XCTAssertEqual(undoBars(graph).count, 3)

        try await graph.interactor.deleteBucket(F.work.id)

        let kinds = graph.bars.storedKinds
        XCTAssertFalse(kinds.contains(.undo(.deletedTask(X.submitExpenses))))
        XCTAssertFalse(kinds.contains(.undo(.completedOutsideSprint(before: X.renewInsurance))))
        XCTAssertTrue(kinds.contains(.undo(.deletedTask(X.payInvoice))))
        XCTAssertEqual(kinds.count, 2)
        XCTAssertTrue(kinds.contains { kind in
            if case .undo(.deletedBucket(let bucket, _, _)) = kind { return bucket.id == F.work.id }
            return false
        })
    }

    func test_EX_AC50_undoOfAnEndedExpiredTaskToast_isNotOffered_noWrite() async throws {
        // Given Submit expenses was deleted from Expired, then its bucket Work was deleted (ending that toast);
        // When undo is called with the ended toast's id;
        // Then UndoError.noLongerAvailable is thrown and the task is not restored into a missing bucket.
        let graph = X.makeGraph(tasks: [X.submitExpenses, X.callDentist])
        try await graph.interactor.deleteTask(X.submitExpenses.id)
        guard let taskBar = undoBars(graph).first else { return XCTFail("no task toast") }
        try await graph.interactor.deleteBucket(F.work.id)

        await assertThrowsForExpired(UndoError.noLongerAvailable) {
            try await graph.interactor.undo(taskBar.id)
        }

        XCTAssertNil(graph.tasks.storedTask(X.submitExpenses.id))
    }
}
