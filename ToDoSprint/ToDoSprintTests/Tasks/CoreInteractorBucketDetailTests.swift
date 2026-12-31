import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+BucketDetail (BT TSD 5.1, 7): the bucket's open tasks with the bucket name joined,
/// ordered by deadline then creation date; nil when the bucket no longer exists. Fake Managers.
@MainActor
final class CoreInteractorBucketDetailTests: XCTestCase {

    private typealias F = TasksFixtures

    private struct Graph {
        let interactor: CoreInteractor
        let tasks: FakeTaskManager
        let buckets: StubBucketManagerForTasks
    }

    private func makeGraph(buckets: [Bucket] = TasksFixtures.allBuckets, tasks: [ToDoSprint.Task] = []) -> Graph {
        let taskManager = FakeTaskManager(tasks: tasks)
        let bucketManager = StubBucketManagerForTasks(buckets: buckets)
        let interactor = CoreInteractor(
            sprintManager: FakeSprintManager(schedule: Fixtures.scheduleSprintOne(evaluatedThrough: F.today)),
            bucketManager: bucketManager,
            taskManager: taskManager,
            dayManager: FakeDayManager(today: F.today, now: F.now)
        )
        return Graph(interactor: interactor, tasks: taskManager, buckets: bucketManager)
    }

    private func placed(_ tasks: [ToDoSprint.Task], in bucket: Bucket) -> [PlacedTask] {
        tasks.map { PlacedTask(task: $0, bucketName: bucket.name) }
    }

    // MARK: AC-18 empty, AC-25 order

    func test_BT_AC18_bucketDetail_emptyBucket_snapshotWithNoTasks() async {
        // Given Inbox holds no tasks (other buckets do); When its detail subscribes;
        // Then the snapshot has the Inbox bucket and an empty task list.
        let graph = makeGraph(tasks: [F.callBank, F.renewPassport])
        let recorder = StreamRecorder(graph.interactor.bucketDetailUpdates(for: F.inbox.id))
        defer { recorder.cancel() }

        let first = await recorder.waitForValues(1).first

        XCTAssertEqual(first, .some(BucketDetailSnapshot(bucket: F.inbox, tasks: [], today: F.today)))
    }

    func test_BT_AC25_bucketDetail_onlyThisBucket_orderedByDeadlineThenCreation_withBucketName() async {
        // Given Work holds a Someday task created first, a Soft task due Wed 16 Jan, two tasks due Thu 10 Jan
        // (Firm created after Soft), and Home holds another task;
        // When Work's detail subscribes;
        // Then only Work's tasks, in the order: 10 Jan Soft (older), 10 Jan Firm, 16 Jan, Someday; each with "Work".
        let someday = F.task(10, title: "Someday first created", bucket: F.work, createdAt: Fixtures.utc(2029, 12, 30, 10))
        let soft16 = F.task(11, title: "Soft 16 Jan", deadline: .soft(F.wed16Jan), bucket: F.work,
                            createdAt: Fixtures.utc(2029, 12, 31, 10))
        let firm10 = F.task(12, title: "Firm 10 Jan", deadline: .firm(F.thu10Jan), bucket: F.work,
                            createdAt: Fixtures.utc(2030, 1, 2, 10))
        let soft10 = F.task(13, title: "Soft 10 Jan", deadline: .soft(F.thu10Jan), bucket: F.work,
                            createdAt: Fixtures.utc(2030, 1, 1, 10))
        let graph = makeGraph(tasks: [someday, F.renewPassport, soft16, firm10, soft10])
        let recorder = StreamRecorder(graph.interactor.bucketDetailUpdates(for: F.work.id))
        defer { recorder.cancel() }

        let first = await recorder.waitForValues(1).first

        XCTAssertEqual(first, .some(BucketDetailSnapshot(bucket: F.work,
                                                         tasks: placed([soft10, firm10, soft16, someday], in: F.work), today: F.today)))
    }

    func test_BT_AC25_bucketDetail_newTask_appearsAtItsOrderedPosition() async throws {
        // Given Work's detail shows "Call bank" (due Thu 10 Jan) and a Someday task;
        // When a task due Fri 4 Jan is created in Work;
        // Then the next snapshot lists it first.
        let someday = F.task(20, title: "Tidy desk", bucket: F.work)
        let graph = makeGraph(tasks: [F.callBank, someday])
        let recorder = StreamRecorder(graph.interactor.bucketDetailUpdates(for: F.work.id))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        let created = try await graph.interactor.createTask(
            TaskDraft(title: "Send invoice", effort: .default, deadlineKind: .soft, deadlineDay: F.tomorrow, bucketID: F.work.id),
            newBucketName: nil, origin: .bucketDetail(F.work.id))
        let values = await recorder.waitForValues(2)

        XCTAssertEqual(values.last??.tasks.map(\.task), [created, F.callBank, someday])
    }

    // MARK: AC-13 moving

    func test_BT_AC13_bucketDetail_movedTask_leavesOldBucket_appearsInNewBucketUnchanged() async throws {
        // Given Work's and Home's details are subscribed and "Call bank" is in Work;
        // When "Call bank" is moved to Home;
        // Then Work no longer lists it and Home lists it with the same title, effort and deadline, named "Home".
        let graph = makeGraph(tasks: [F.callBank, F.renewPassport])
        let work = StreamRecorder(graph.interactor.bucketDetailUpdates(for: F.work.id))
        let home = StreamRecorder(graph.interactor.bucketDetailUpdates(for: F.home.id))
        defer { work.cancel(); home.cancel() }
        _ = await work.waitForValues(1)
        _ = await home.waitForValues(1)

        _ = try await graph.interactor.updateTask(
            F.callBank.id,
            with: TaskDraft(title: "Call bank", effort: F.effort(2), deadlineKind: .firm, deadlineDay: F.thu10Jan,
                            bucketID: F.home.id))
        let workValues = await work.waitForValues(2)
        let homeValues = await home.waitForValues(2)

        XCTAssertEqual(workValues.last??.tasks, [])
        var moved = F.callBank
        moved.bucketID = F.home.id
        XCTAssertEqual(homeValues.last??.tasks, placed([moved, F.renewPassport], in: F.home))
        XCTAssertEqual(homeValues.last??.tasks.first?.task.title, "Call bank")
        XCTAssertEqual(homeValues.last??.tasks.first?.task.effort.points, 2)
        XCTAssertEqual(homeValues.last??.tasks.first?.task.deadline, .firm(F.thu10Jan))
    }

    // MARK: Bucket changes

    func test_BT_bucketDetail_unknownBucket_isNil() async {
        // Given no bucket with that id; When its detail subscribes; Then nil (the View pops to My Buckets).
        let graph = makeGraph(tasks: [F.callBank])
        let recorder = StreamRecorder(graph.interactor.bucketDetailUpdates(for: F.bucketID(99)))
        defer { recorder.cancel() }
        let first = await recorder.waitForValues(1).first
        XCTAssertEqual(first, .some(nil))
    }

    func test_BT_bucketDetail_bucketDeletedWhileOpen_emitsNil() async throws {
        // Given Work's detail is subscribed; When Work is deleted elsewhere; Then nil follows.
        let graph = makeGraph(tasks: [F.callBank])
        let recorder = StreamRecorder(graph.interactor.bucketDetailUpdates(for: F.work.id))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await graph.buckets.delete(F.work.id)
        let values = await recorder.waitForValues(2)

        XCTAssertEqual(values.last, .some(nil))
    }

    func test_BT_bucketDetail_bucketRenamed_snapshotShowsNewName() async throws {
        // Given Work's detail is subscribed; When Work is renamed "Office";
        // Then the next snapshot has the bucket named "Office" and its tasks joined with "Office".
        let graph = makeGraph(tasks: [F.callBank])
        let recorder = StreamRecorder(graph.interactor.bucketDetailUpdates(for: F.work.id))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await graph.buckets.rename(F.work.id, to: "Office")
        let values = await recorder.waitForValues(2)

        XCTAssertEqual(values.last??.bucket.name, "Office")
        XCTAssertEqual(values.last??.tasks.map(\.bucketName), ["Office"])
    }

    func test_BT_AC18_bucketDetail_lastTaskDeleted_becomesEmpty() async throws {
        // Given Work holds only "Call bank"; When it is deleted elsewhere; Then the next snapshot has no tasks.
        let graph = makeGraph(tasks: [F.callBank])
        let recorder = StreamRecorder(graph.interactor.bucketDetailUpdates(for: F.work.id))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await graph.tasks.delete([F.callBank.id])
        let values = await recorder.waitForValues(2)

        XCTAssertEqual(values.last, .some(BucketDetailSnapshot(bucket: F.work, tasks: [], today: F.today)))
    }
}
