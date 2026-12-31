import Foundation
import Synchronization
@testable import ToDoSprint

/// In-memory `TaskManager` (Track 2) with the protocol's contract: insertion order kept, each write
/// emits on `taskUpdates()` (current value first, equal consecutive values dropped per subscriber).
/// Each write can be made to fail with a `PersistenceError`; a failed write changes nothing.
final class FakeTaskManager: TaskManager {
    enum Call: Equatable {
        case insert(TaskID)
        case update(TaskID)
        case delete([TaskID])
    }

    private struct Subscriber {
        let continuation: AsyncStream<[ToDoSprint.Task]>.Continuation
        var last: [ToDoSprint.Task]?
    }

    private struct State {
        var stored: [ToDoSprint.Task]
        var calls: [Call] = []
        var insertError: PersistenceError?
        var updateError: PersistenceError?
        var deleteError: PersistenceError?
        var readError: PersistenceError?
        var subscribers: [UUID: Subscriber] = [:]
    }

    private let state: Mutex<State>

    init(tasks: [ToDoSprint.Task] = []) {
        state = Mutex(State(stored: tasks))
    }

    // MARK: Test controls

    var storedTasks: [ToDoSprint.Task] { state.withLock { $0.stored } }
    var calls: [Call] { state.withLock { $0.calls } }
    /// Write attempts (successful or failed).
    var writeCount: Int { state.withLock { $0.calls.count } }

    func failInsert(with error: PersistenceError?) { state.withLock { $0.insertError = error } }
    func failUpdate(with error: PersistenceError?) { state.withLock { $0.updateError = error } }
    func failDelete(with error: PersistenceError?) { state.withLock { $0.deleteError = error } }
    func failReads(with error: PersistenceError?) { state.withLock { $0.readError = error } }

    /// Simulates a write made elsewhere.
    func setTasks(_ tasks: [ToDoSprint.Task]) {
        state.withLock { $0.stored = tasks }
        broadcast()
    }

    // MARK: TaskManager

    func tasks() async throws -> [ToDoSprint.Task] {
        let (error, stored) = state.withLock { ($0.readError, $0.stored) }
        if let error { throw error }
        return stored
    }

    func taskUpdates() -> AsyncStream<[ToDoSprint.Task]> {
        let (stream, continuation) = AsyncStream<[ToDoSprint.Task]>.makeStream()
        let id = UUID()
        let current = state.withLock { state -> [ToDoSprint.Task] in
            state.subscribers[id] = Subscriber(continuation: continuation, last: state.stored)
            return state.stored
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { state in
                state.subscribers[id] = nil
            }
        }
        continuation.yield(current)
        return stream
    }

    func task(_ id: TaskID) async throws -> ToDoSprint.Task? {
        try await tasks().first { $0.id == id }
    }

    func tasks(inBucket id: BucketID) async throws -> [ToDoSprint.Task] {
        try await tasks().filter { $0.bucketID == id }
    }

    func insert(_ task: ToDoSprint.Task) async throws {
        let error = state.withLock { state -> PersistenceError? in
            state.calls.append(.insert(task.id))
            if let error = state.insertError { return error }
            state.stored.append(task)
            return nil
        }
        if let error { throw error }
        broadcast()
    }

    func update(_ task: ToDoSprint.Task) async throws {
        let error = state.withLock { state -> PersistenceError? in
            state.calls.append(.update(task.id))
            if let error = state.updateError { return error }
            guard let index = state.stored.firstIndex(where: { $0.id == task.id }) else { return nil }
            state.stored[index] = task
            return nil
        }
        if let error { throw error }
        broadcast()
    }

    func delete(_ ids: [TaskID]) async throws {
        let error = state.withLock { state -> PersistenceError? in
            state.calls.append(.delete(ids))
            if let error = state.deleteError { return error }
            state.stored.removeAll { ids.contains($0.id) }
            return nil
        }
        if let error { throw error }
        broadcast()
    }

    /// Iteration 2 stub compile fix: updates each task in turn.
    func update(_ tasks: [ToDoSprint.Task]) async throws {
        for task in tasks { try await update(task) }
    }

    /// Iteration 2 stub compile fix: no-op.
    func restore(_ tasks: [ToDoSprint.Task]) async throws {}

    // MARK: Private

    private func broadcast() {
        let pending = state.withLock { state -> [(AsyncStream<[ToDoSprint.Task]>.Continuation, [ToDoSprint.Task])] in
            var result: [(AsyncStream<[ToDoSprint.Task]>.Continuation, [ToDoSprint.Task])] = []
            for (id, subscriber) in state.subscribers where subscriber.last != state.stored {
                result.append((subscriber.continuation, state.stored))
                state.subscribers[id]?.last = state.stored
            }
            return result
        }
        for (continuation, value) in pending { continuation.yield(value) }
    }
}
