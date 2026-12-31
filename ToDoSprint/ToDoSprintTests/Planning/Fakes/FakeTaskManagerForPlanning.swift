import Foundation
import Synchronization
@testable import ToDoSprint

/// In-memory `TaskManager` for the iteration 4 Track B (planning) CoreInteractor tests, with the whole protocol
/// contract: insertion order kept; `restore` is a real upsert (same id and createdAt); `update([Task])`
/// and `replaceIfUnchanged` are all-or-nothing; each successful write emits on `taskUpdates()` (current
/// value first, equal consecutive values dropped per subscriber). Every write is recorded, and each kind
/// of write can be made to fail with a `PersistenceError`; a failed write changes nothing.
final class FakeTaskManagerForPlanning: TaskManager {
    enum Call: Equatable {
        case insert(TaskID)
        case update(TaskID)
        case updateMany([TaskID])
        case replaceIfUnchanged([TaskID])
        case delete([TaskID])
        case restore([TaskID])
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
        var replaceError: PersistenceError?
        var deleteError: PersistenceError?
        var restoreError: PersistenceError?
        var subscribers: [UUID: Subscriber] = [:]
    }

    private let state: Mutex<State>

    init(tasks: [ToDoSprint.Task] = []) {
        state = Mutex(State(stored: tasks))
    }

    // MARK: Test controls

    var storedTasks: [ToDoSprint.Task] { state.withLock { $0.stored } }
    var calls: [Call] { state.withLock { $0.calls } }

    /// The calls that write user data (the day evaluation's `replaceIfUnchanged` is left out, so a test
    /// can count the writes of one user action even when an evaluation also runs).
    var userWriteCalls: [Call] {
        calls.filter { call in
            if case .replaceIfUnchanged = call { return false }
            return true
        }
    }

    func storedTask(_ id: TaskID) -> ToDoSprint.Task? {
        storedTasks.first { $0.id == id }
    }

    func failInsert(with error: PersistenceError?) { state.withLock { $0.insertError = error } }
    func failUpdate(with error: PersistenceError?) { state.withLock { $0.updateError = error } }
    func failReplace(with error: PersistenceError?) { state.withLock { $0.replaceError = error } }
    func failDelete(with error: PersistenceError?) { state.withLock { $0.deleteError = error } }
    func failRestore(with error: PersistenceError?) { state.withLock { $0.restoreError = error } }

    /// Simulates a write made elsewhere (for example the day evaluation moving a task into Expired).
    func setTasks(_ tasks: [ToDoSprint.Task]) {
        state.withLock { $0.stored = tasks }
        broadcast()
    }

    // MARK: TaskManager

    func tasks() async throws -> [ToDoSprint.Task] {
        storedTasks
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
        storedTask(id)
    }

    func tasks(inBucket id: BucketID) async throws -> [ToDoSprint.Task] {
        storedTasks.filter { $0.bucketID == id }
    }

    func insert(_ task: ToDoSprint.Task) async throws {
        try write(.insert(task.id), error: \.insertError) { stored in
            stored.append(task)
        }
    }

    func update(_ task: ToDoSprint.Task) async throws {
        try write(.update(task.id), error: \.updateError) { stored in
            guard let index = stored.firstIndex(where: { $0.id == task.id }) else { return }
            stored[index] = task
        }
    }

    func update(_ tasks: [ToDoSprint.Task]) async throws {
        try write(.updateMany(tasks.map(\.id)), error: \.updateError) { stored in
            for task in tasks {
                guard let index = stored.firstIndex(where: { $0.id == task.id }) else { continue }
                stored[index] = task
            }
        }
    }

    func replaceIfUnchanged(_ replacements: [TaskReplacement]) async throws -> Set<TaskID> {
        var skipped: Set<TaskID> = []
        try write(.replaceIfUnchanged(replacements.map(\.updated.id)), error: \.replaceError) { stored in
            for replacement in replacements {
                guard let index = stored.firstIndex(where: { $0.id == replacement.updated.id }),
                      stored[index] == replacement.expected
                else {
                    skipped.insert(replacement.updated.id)
                    continue
                }
                stored[index] = replacement.updated
            }
        }
        return skipped
    }

    func delete(_ ids: [TaskID]) async throws {
        try write(.delete(ids), error: \.deleteError) { stored in
            stored.removeAll { ids.contains($0.id) }
        }
    }

    func restore(_ tasks: [ToDoSprint.Task]) async throws {
        try write(.restore(tasks.map(\.id)), error: \.restoreError) { stored in
            for task in tasks {
                if let index = stored.firstIndex(where: { $0.id == task.id }) {
                    stored[index] = task
                } else {
                    stored.append(task)
                }
            }
        }
    }

    // MARK: Private

    private func write(
        _ call: Call,
        error keyPath: KeyPath<State, PersistenceError?>,
        _ change: (inout [ToDoSprint.Task]) -> Void
    ) throws {
        let failure = state.withLock { state -> PersistenceError? in
            state.calls.append(call)
            if let error = state[keyPath: keyPath] { return error }
            change(&state.stored)
            return nil
        }
        if let failure { throw failure }
        broadcast()
    }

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
