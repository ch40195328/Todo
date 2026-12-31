import Foundation
@testable import ToDoSprint

/// Fake S-10 feature protocol. The test pushes snapshots and decides how each `markDone` / `deleteTask`
/// call ends: queued errors are thrown first, in order; with none queued the call succeeds. With
/// `holdsCalls` set, each call waits until `releaseHeldCalls()`, so a test can act while a call is in flight.
@MainActor
final class FakeExpiredListInteractor: ExpiredListInteractor {
    enum Call: Equatable {
        case markDone(TaskID)
        case deleteTask(TaskID)
    }

    private var continuations: [AsyncStream<ExpiredListSnapshot>.Continuation] = []
    private var current: ExpiredListSnapshot?
    private var held: [CheckedContinuation<Void, Never>] = []

    private(set) var subscriptionCount = 0
    private(set) var calls: [Call] = []
    /// Thrown by the next calls, first in first out.
    var errors: [any Error] = []
    var holdsCalls = false

    init(snapshot: ExpiredListSnapshot? = nil) {
        current = snapshot
    }

    var heldCallCount: Int { held.count }

    func send(_ snapshot: ExpiredListSnapshot) {
        current = snapshot
        for continuation in continuations { continuation.yield(snapshot) }
    }

    func releaseHeldCalls() {
        let waiting = held
        held = []
        for continuation in waiting { continuation.resume() }
    }

    // MARK: ExpiredListInteractor

    func expiredListUpdates() -> AsyncStream<ExpiredListSnapshot> {
        subscriptionCount += 1
        let (stream, continuation) = AsyncStream<ExpiredListSnapshot>.makeStream()
        continuations.append(continuation)
        if let current { continuation.yield(current) }
        return stream
    }

    func markDone(_ taskID: TaskID) async throws {
        try await perform(.markDone(taskID))
    }

    func deleteTask(_ taskID: TaskID) async throws {
        try await perform(.deleteTask(taskID))
    }

    private func perform(_ call: Call) async throws {
        calls.append(call)
        if holdsCalls {
            await withCheckedContinuation { held.append($0) }
        }
        if !errors.isEmpty { throw errors.removeFirst() }
    }
}

/// Fake S-11 feature protocol. The test pushes snapshots (nil included) and decides how each `extend`
/// call ends: queued errors are thrown first, in order. Every call is also written to `events`, which a
/// test can share with a recording `ExtendHost.beforeApply` to check the order.
@MainActor
final class FakeExtendInteractor: ExtendInteractor {
    struct ExtendCall: Equatable {
        let taskID: TaskID
        let request: ExtendRequest
    }

    private var continuations: [AsyncStream<ExtendSnapshot?>.Continuation] = []
    private var current: ExtendSnapshot??

    private(set) var subscribedTaskIDs: [TaskID] = []
    private(set) var extendCalls: [ExtendCall] = []
    /// Thrown by the next `extend` calls, first in first out.
    var errors: [any Error] = []
    let events: ExtendEventLog

    init(snapshot: ExtendSnapshot?? = .none, events: ExtendEventLog = ExtendEventLog()) {
        current = snapshot
        self.events = events
    }

    func send(_ snapshot: ExtendSnapshot?) {
        current = .some(snapshot)
        for continuation in continuations { continuation.yield(snapshot) }
    }

    func extendUpdates(for taskID: TaskID) -> AsyncStream<ExtendSnapshot?> {
        subscribedTaskIDs.append(taskID)
        let (stream, continuation) = AsyncStream<ExtendSnapshot?>.makeStream()
        continuations.append(continuation)
        if case .some(let snapshot) = current { continuation.yield(snapshot) }
        return stream
    }

    func extend(_ taskID: TaskID, with request: ExtendRequest) async throws {
        extendCalls.append(ExtendCall(taskID: taskID, request: request))
        events.append("extend")
        if !errors.isEmpty { throw errors.removeFirst() }
    }
}

/// The order in which `beforeApply` and `extend` ran.
@MainActor
final class ExtendEventLog {
    private(set) var entries: [String] = []
    func append(_ entry: String) { entries.append(entry) }
}

/// Fake S-05 / S-12 feature protocol for the Track B editor tests. The test pushes snapshots and decides
/// how each `updateTask` call ends (queued errors first). The task commands are recorded.
@MainActor
final class FakeTaskEditorInteractorForExpired: TaskEditorInteractor {
    struct UpdateCall: Equatable {
        let taskID: TaskID
        let draft: TaskDraft
    }

    enum CommandCall: Equatable {
        case markDone(TaskID)
        case deleteTask(TaskID)
        case addToSprint(TaskID, SprintSlot)
        case sendBackToBucket(TaskID)
        case markNotDone(TaskID)
    }

    private var snapshotContinuations: [AsyncStream<TaskEditorSnapshot?>.Continuation] = []
    private var currentSnapshot: TaskEditorSnapshot??

    private(set) var updateCalls: [UpdateCall] = []
    private(set) var commandCalls: [CommandCall] = []
    private(set) var createCallCount = 0
    /// Thrown by the next `updateTask` calls, first in first out.
    var updateErrors: [any Error] = []

    init(snapshot: TaskEditorSnapshot?? = .none) {
        currentSnapshot = snapshot
    }

    func sendSnapshot(_ snapshot: TaskEditorSnapshot?) {
        currentSnapshot = .some(snapshot)
        for continuation in snapshotContinuations { continuation.yield(snapshot) }
    }

    func newTaskContextUpdates(origin: TaskEditorOrigin) -> AsyncStream<NewTaskContext> {
        AsyncStream<NewTaskContext>.makeStream().stream
    }

    func taskEditorUpdates(for taskID: TaskID) -> AsyncStream<TaskEditorSnapshot?> {
        let (stream, continuation) = AsyncStream<TaskEditorSnapshot?>.makeStream()
        snapshotContinuations.append(continuation)
        if case .some(let snapshot) = currentSnapshot { continuation.yield(snapshot) }
        return stream
    }

    func createTask(_ draft: TaskDraft, newBucketName: String?, origin: TaskEditorOrigin) async throws -> ToDoSprint.Task {
        createCallCount += 1
        return Self.task(from: draft, id: TaskID(rawValue: UUID()), expiredOn: nil)
    }

    func updateTask(_ taskID: TaskID, with draft: TaskDraft) async throws -> ToDoSprint.Task {
        updateCalls.append(UpdateCall(taskID: taskID, draft: draft))
        if !updateErrors.isEmpty { throw updateErrors.removeFirst() }
        return Self.task(from: draft, id: taskID, expiredOn: nil)
    }

    func markDone(_ taskID: TaskID) async throws { commandCalls.append(.markDone(taskID)) }
    func deleteTask(_ taskID: TaskID) async throws { commandCalls.append(.deleteTask(taskID)) }
    func addToSprint(_ taskID: TaskID, slot: SprintSlot) async throws { commandCalls.append(.addToSprint(taskID, slot)) }
    func sendBackToBucket(_ taskID: TaskID) async throws { commandCalls.append(.sendBackToBucket(taskID)) }
    func markNotDone(_ taskID: TaskID) async throws { commandCalls.append(.markNotDone(taskID)) }

    private static func task(from draft: TaskDraft, id: TaskID, expiredOn: CalendarDay?) -> ToDoSprint.Task {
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
            expiredOn: expiredOn,
            createdAt: ExpiredFixtures.now
        )
    }
}
