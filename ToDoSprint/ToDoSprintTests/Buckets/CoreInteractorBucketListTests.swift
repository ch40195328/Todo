import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+BucketList (BT TSD 5.1, 5.3 "Delete bucket", iteration 1: no Expired, no undo) with fake Managers.
@MainActor
final class CoreInteractorBucketListTests: XCTestCase {

    private let inbox = BucketFixtures.bucket(1, "Inbox", minute: 0)
    private let work = BucketFixtures.bucket(2, "Work", minute: 1)
    private let home = BucketFixtures.bucket(3, "Home", minute: 2)

    private func summaries(_ rows: [(Bucket, Int)]) -> BucketListSnapshot {
        BucketFixtures.snapshot(rows)
    }

    // MARK: Snapshot (AC-1, AC-3, AC-17)

    func test_BT_AC1_bucketListUpdates_creationOrder_withOpenTaskCounts() async {
        // Given Inbox (no tasks), Work (3 tasks) and Home (1 task), in creation order;
        // When subscribing; Then the first snapshot lists them in that order with counts 0, 3, 1.
        let tasks = [
            BucketFixtures.task(1, in: work), BucketFixtures.task(2, in: work, minute: 1),
            BucketFixtures.task(3, in: work, minute: 2), BucketFixtures.task(4, in: home, minute: 3),
        ]
        let graph = Track1Graph(buckets: [inbox, work, home], tasks: tasks)
        let recorder = Track1StreamRecorder(graph.interactor.bucketListUpdates())
        defer { recorder.cancel() }

        let snapshots = await recorder.waitForValues(1)

        XCTAssertEqual(snapshots.first, summaries([(inbox, 0), (work, 3), (home, 1)]))
    }

    func test_BT_AC17_bucketListUpdates_firstLaunch_inboxWithNoTasks() async {
        // Given only the seeded Inbox and no task; Then the snapshot is [Inbox, 0].
        let graph = Track1Graph(buckets: [inbox])
        let recorder = Track1StreamRecorder(graph.interactor.bucketListUpdates())
        defer { recorder.cancel() }

        let snapshots = await recorder.waitForValues(1)

        XCTAssertEqual(snapshots.first, summaries([(inbox, 0)]))
    }

    func test_BT_AC31_bucketListUpdates_noBuckets_emitsEmptySnapshot() async {
        // Given every bucket was deleted; Then the snapshot has no buckets (the list shows "No buckets").
        let graph = Track1Graph(buckets: [])
        let recorder = Track1StreamRecorder(graph.interactor.bucketListUpdates())
        defer { recorder.cancel() }

        let snapshots = await recorder.waitForValues(1)

        XCTAssertEqual(snapshots.first, summaries([]))
    }

    func test_BT_AC1_bucketListUpdates_newBucket_appearsLast() async throws {
        // Given Inbox and Work; When "Home" is created; Then a new snapshot lists Inbox, Work, Home (0 tasks).
        let graph = Track1Graph(buckets: [inbox, work])
        let recorder = Track1StreamRecorder(graph.interactor.bucketListUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        let created = try await graph.interactor.createBucket(named: "Home")
        let snapshots = await recorder.waitForValues(2)

        XCTAssertEqual(snapshots.last, summaries([(inbox, 0), (work, 0), (created, 0)]))
    }

    func test_BT_AC3_bucketListUpdates_rename_showsNewNameInPlace() async throws {
        // Given Inbox, Work (1 task), Home; When "Work" is renamed "Office";
        // Then the next snapshot shows "Office" in Work's position with its count unchanged.
        let graph = Track1Graph(buckets: [inbox, work, home], tasks: [BucketFixtures.task(1, in: work)])
        let recorder = Track1StreamRecorder(graph.interactor.bucketListUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        _ = try await graph.interactor.renameBucket(work.id, to: "Office")
        let snapshots = await recorder.waitForValues(2)

        let office = Bucket(id: work.id, name: "Office", createdAt: work.createdAt)
        XCTAssertEqual(snapshots.last, summaries([(inbox, 0), (office, 1), (home, 0)]))
    }

    func test_BT_AC1_bucketListUpdates_taskChange_updatesCount() async {
        // Given Work with no tasks; When a task is saved into Work elsewhere (the editor);
        // Then a new snapshot shows Work with 1 task.
        let graph = Track1Graph(buckets: [work])
        let recorder = Track1StreamRecorder(graph.interactor.bucketListUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        graph.taskManager.setTasks([BucketFixtures.task(1, in: work)])
        let snapshots = await recorder.waitForValues(2)

        XCTAssertEqual(snapshots.last, summaries([(work, 1)]))
    }

    func test_bucketListUpdates_dropsEqualConsecutiveSnapshots() async {
        // Stream contract (BT TSD 7), not an AC: Given Work with 1 task; When a task of no listed bucket changes
        // (the counts stay the same); Then no second, equal snapshot is emitted.
        let graph = Track1Graph(buckets: [work], tasks: [BucketFixtures.task(1, in: work)])
        let recorder = Track1StreamRecorder(graph.interactor.bucketListUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        let orphan = BucketFixtures.task(2, in: BucketFixtures.bucket(9, "Gone"))
        graph.taskManager.setTasks([BucketFixtures.task(1, in: work), orphan])
        let snapshots = await recorder.waitForValues(2, timeout: .milliseconds(300))

        XCTAssertEqual(snapshots, [summaries([(work, 1)])])
    }

    // MARK: Deletion summary (AC-4, O-4)

    func test_BT_AC4_deletionSummary_countsTheBucketsTasks() async throws {
        // Given Work with 3 tasks and Home with 1; When asking the deletion summary of Work;
        // Then name "Work" and 3 open tasks (3 deleted).
        let tasks = [
            BucketFixtures.task(1, in: work), BucketFixtures.task(2, in: work, minute: 1),
            BucketFixtures.task(3, in: work, minute: 2), BucketFixtures.task(4, in: home, minute: 3),
        ]
        let graph = Track1Graph(buckets: [work, home], tasks: tasks)

        let summary = try await graph.interactor.deletionSummary(for: work.id)

        XCTAssertEqual(summary, BucketDeletionSummary(bucketName: "Work", openTaskCount: 3))
        XCTAssertEqual(summary.deletedTaskCount, 3)
    }

    func test_BT_AC4_deletionSummary_emptyBucket_zero() async throws {
        // Given Home with no tasks; Then its summary is ("Home", 0).
        let graph = Track1Graph(buckets: [work, home], tasks: [BucketFixtures.task(1, in: work)])

        let summary = try await graph.interactor.deletionSummary(for: home.id)

        XCTAssertEqual(summary, BucketDeletionSummary(bucketName: "Home", openTaskCount: 0))
    }

    func test_BT_AC4_deletionSummary_unknownBucket_throwsBucketNotFound() async {
        // Given only Work; When asking the summary of a bucket that no longer exists; Then .bucketNotFound.
        let graph = Track1Graph(buckets: [work])

        await track1AssertThrows(TaskActionError.bucketNotFound) {
            try await graph.interactor.deletionSummary(for: BucketFixtures.id(99))
        }
    }

    func test_BT_AC5_deletionSummary_writesNothing() async throws {
        // Given Work with a task; When only the summary is read (the prompt shows, then the user may cancel);
        // Then nothing is written anywhere.
        let graph = Track1Graph(buckets: [work], tasks: [BucketFixtures.task(1, in: work)])

        _ = try await graph.interactor.deletionSummary(for: work.id)

        XCTAssertEqual(graph.bucketManager.writeCalls, [])
        XCTAssertEqual(graph.taskManager.writeCalls, [])
    }

    // MARK: Delete bucket (AC-4)

    func test_BT_AC4_deleteBucket_removesBucketAndAllItsTasks_othersUntouched() async throws {
        // Given Work with 2 tasks and Home with 1; When Work is deleted;
        // Then Work is gone, its 2 tasks are deleted, Home and its task stay.
        let workTasks = [BucketFixtures.task(1, in: work), BucketFixtures.task(2, in: work, minute: 1)]
        let homeTask = BucketFixtures.task(3, in: home, minute: 2)
        let graph = Track1Graph(buckets: [work, home], tasks: workTasks + [homeTask])

        try await graph.interactor.deleteBucket(work.id)

        XCTAssertEqual(graph.bucketManager.storedBuckets, [home])
        XCTAssertEqual(graph.taskManager.storedTasks, [homeTask])
        let deletedIDs = graph.taskManager.writeCalls.compactMap { call -> Set<TaskID>? in
            if case .delete(let ids) = call { return Set(ids) }
            return nil
        }
        XCTAssertEqual(deletedIDs, [Set(workTasks.map(\.id))], "one delete of exactly Work's tasks")
    }

    func test_BT_AC4_deleteBucket_noTasks_removesBucket() async throws {
        // Given Home with no tasks; When it is deleted; Then it is gone and no task is removed.
        let workTask = BucketFixtures.task(1, in: work)
        let graph = Track1Graph(buckets: [work, home], tasks: [workTask])

        try await graph.interactor.deleteBucket(home.id)

        XCTAssertEqual(graph.bucketManager.storedBuckets, [work])
        XCTAssertEqual(graph.taskManager.storedTasks, [workTask])
    }

    func test_BT_AC4_deleteBucket_lastBucket_listBecomesEmpty() async throws {
        // Given only Inbox is left; When it is deleted; Then the list snapshot has no buckets.
        let graph = Track1Graph(buckets: [inbox])
        let recorder = Track1StreamRecorder(graph.interactor.bucketListUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await graph.interactor.deleteBucket(inbox.id)
        let snapshots = await recorder.waitForValues(2)

        XCTAssertEqual(snapshots.last, summaries([]))
    }

    func test_BT_AC4_deleteBucket_listSnapshotDropsTheRow() async throws {
        // Given Inbox, Work (1 task), Home; When Work is deleted; Then the list ends as Inbox, Home.
        let graph = Track1Graph(buckets: [inbox, work, home], tasks: [BucketFixtures.task(1, in: work)])
        let recorder = Track1StreamRecorder(graph.interactor.bucketListUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await graph.interactor.deleteBucket(work.id)
        _ = await track1WaitUntil { recorder.values.last == self.summaries([(self.inbox, 0), (self.home, 0)]) }

        XCTAssertEqual(recorder.values.last, summaries([(inbox, 0), (home, 0)]))
    }

    func test_BT_AC4_deleteBucket_taskDeleteFails_restoresBucket_rethrows() async {
        // Given Work with 2 tasks and the task store rejecting the delete;
        // When Work is deleted; Then the bucket is restored as it was (compensation, same id, name, createdAt),
        // the error is rethrown (the user sees "Nothing was changed."), and both tasks are still there.
        let workTasks = [BucketFixtures.task(1, in: work), BucketFixtures.task(2, in: work, minute: 1)]
        let graph = Track1Graph(buckets: [work, home], tasks: workTasks)
        graph.taskManager.fail(.delete, with: .saveFailed)

        await track1AssertThrows(PersistenceError.saveFailed) {
            try await graph.interactor.deleteBucket(work.id)
        }

        XCTAssertEqual(graph.bucketManager.storedBuckets, [work, home])
        XCTAssertTrue(graph.bucketManager.writeCalls.contains(.restore(work)), "calls: \(graph.bucketManager.writeCalls)")
        XCTAssertEqual(graph.taskManager.storedTasks, workTasks)
    }

    func test_BT_AC4_deleteBucket_bucketDeleteFails_rethrows_noTaskDeleted() async {
        // Given the bucket store rejects the delete; When Work is deleted;
        // Then saveFailed is thrown and no task is deleted.
        let workTasks = [BucketFixtures.task(1, in: work)]
        let graph = Track1Graph(buckets: [work], tasks: workTasks)
        graph.bucketManager.fail(.delete, with: .saveFailed)

        await track1AssertThrows(PersistenceError.saveFailed) {
            try await graph.interactor.deleteBucket(work.id)
        }

        XCTAssertEqual(graph.bucketManager.storedBuckets, [work])
        XCTAssertEqual(graph.taskManager.storedTasks, workTasks)
        XCTAssertEqual(graph.taskManager.writeCalls, [])
    }

    func test_BT_AC4_deleteBucket_retryAfterFailure_succeedsOnce() async throws {
        // Given the first delete failed on the tasks and was compensated; When "Try Again" deletes again
        // with the store working; Then Work and its task are gone and exactly one Work existed throughout.
        let graph = Track1Graph(buckets: [work, home], tasks: [BucketFixtures.task(1, in: work)])
        graph.taskManager.fail(.delete, with: .saveFailed)
        await track1AssertThrows(PersistenceError.saveFailed) {
            try await graph.interactor.deleteBucket(work.id)
        }

        graph.taskManager.fail(.delete, with: nil)
        try await graph.interactor.deleteBucket(work.id)

        XCTAssertEqual(graph.bucketManager.storedBuckets, [home])
        XCTAssertEqual(graph.taskManager.storedTasks, [])
    }
}
