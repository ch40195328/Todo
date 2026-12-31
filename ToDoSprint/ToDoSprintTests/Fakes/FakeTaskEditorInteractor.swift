import Foundation
@testable import ToDoSprint

/// Fake S-05 feature protocol (iteration 1 subset). The test pushes contexts and snapshots, and decides
/// how each `createTask` / `updateTask` call ends: queued errors are thrown first, in order; with none
/// queued the call succeeds and returns a task built from the draft.
@MainActor
final class FakeTaskEditorInteractor: TaskEditorInteractor {
    struct CreateCall: Equatable {
        let draft: TaskDraft
        let newBucketName: String?
        let origin: TaskEditorOrigin
    }

    struct UpdateCall: Equatable {
        let taskID: TaskID
        let draft: TaskDraft
    }

    private var contextContinuations: [AsyncStream<NewTaskContext>.Continuation] = []
    private var currentContext: NewTaskContext?
    private var snapshotContinuations: [AsyncStream<TaskEditorSnapshot?>.Continuation] = []
    private var currentSnapshot: TaskEditorSnapshot??

    private(set) var contextOrigins: [TaskEditorOrigin] = []
    private(set) var snapshotTaskIDs: [TaskID] = []
    private(set) var createCalls: [CreateCall] = []
    private(set) var updateCalls: [UpdateCall] = []

    /// Thrown by the next `createTask` calls, first in first out.
    var createErrors: [any Error] = []
    /// Thrown by the next `updateTask` calls, first in first out.
    var updateErrors: [any Error] = []

    init(context: NewTaskContext? = nil, snapshot: TaskEditorSnapshot?? = .none) {
        self.currentContext = context
        self.currentSnapshot = snapshot
    }

    func sendContext(_ context: NewTaskContext) {
        currentContext = context
        for continuation in contextContinuations { continuation.yield(context) }
    }

    func sendSnapshot(_ snapshot: TaskEditorSnapshot?) {
        currentSnapshot = .some(snapshot)
        for continuation in snapshotContinuations { continuation.yield(snapshot) }
    }

    // MARK: TaskEditorInteractor

    func newTaskContextUpdates(origin: TaskEditorOrigin) -> AsyncStream<NewTaskContext> {
        contextOrigins.append(origin)
        let (stream, continuation) = AsyncStream<NewTaskContext>.makeStream()
        contextContinuations.append(continuation)
        if let currentContext { continuation.yield(currentContext) }
        return stream
    }

    func taskEditorUpdates(for taskID: TaskID) -> AsyncStream<TaskEditorSnapshot?> {
        snapshotTaskIDs.append(taskID)
        let (stream, continuation) = AsyncStream<TaskEditorSnapshot?>.makeStream()
        snapshotContinuations.append(continuation)
        if case .some(let snapshot) = currentSnapshot { continuation.yield(snapshot) }
        return stream
    }

    func createTask(_ draft: TaskDraft, newBucketName: String?, origin: TaskEditorOrigin) async throws -> ToDoSprint.Task {
        createCalls.append(CreateCall(draft: draft, newBucketName: newBucketName, origin: origin))
        if !createErrors.isEmpty { throw createErrors.removeFirst() }
        return Self.task(from: draft, id: TaskID(rawValue: UUID()))
    }

    func updateTask(_ taskID: TaskID, with draft: TaskDraft) async throws -> ToDoSprint.Task {
        updateCalls.append(UpdateCall(taskID: taskID, draft: draft))
        if !updateErrors.isEmpty { throw updateErrors.removeFirst() }
        return Self.task(from: draft, id: taskID)
    }

    // Iteration 2 stub compile fix: the task actions do nothing.
    func markDone(_ taskID: TaskID) async throws {}
    func deleteTask(_ taskID: TaskID) async throws {}
    func addToSprint(_ taskID: TaskID, slot: SprintSlot) async throws {}
    func sendBackToBucket(_ taskID: TaskID) async throws {}
    func markNotDone(_ taskID: TaskID) async throws {}

    private static func task(from draft: TaskDraft, id: TaskID) -> ToDoSprint.Task {
        let deadline: Deadline
        switch (draft.deadlineKind, draft.deadlineDay) {
        case (.firm, .some(let day)): deadline = .firm(day)
        case (.soft, .some(let day)): deadline = .soft(day)
        default: deadline = .someday
        }
        return ToDoSprint.Task(
            id: id,
            title: draft.title.trimmingCharacters(in: .whitespacesAndNewlines),
            effort: draft.effort,
            deadline: deadline,
            bucketID: draft.bucketID ?? BucketID(rawValue: UUID()),
            createdAt: TasksFixtures.now
        )
    }
}
