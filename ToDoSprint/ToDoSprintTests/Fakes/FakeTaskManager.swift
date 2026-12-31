import Foundation
import Synchronization
@testable import ToDoSprint

/// In-memory `TaskManager` (Track 2) with the protocol's contract: insertion order kept, each write
/// emits on `taskUpdates()` (current value first, equal consecutive values dropped per subscriber).
/// Each write can be made to fail with a `PersistenceError`; a failed write changes nothing.
/// Iteration 3 (Track A): `replaceIfUnchanged` is a real compare-and-replace (SP TSD 4.4, 9.3), one
/// emission per successful batch; a test can make it fail or edit tasks just before the next compare
/// (a user edit during an evaluation). `restore` is a real upsert (BT TSD 5.4).
final class FakeTaskManager: TaskManager {
    /// One `replaceIfUnchanged` call: the IDs asked for and the IDs skipped (nil when it threw).
    struct ReplaceBatch: Equatable, Sendable {
        let ids: [TaskID]
        let skipped: Set<TaskID>?
    }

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
        var replaceError: PersistenceError?
        var restoreError: PersistenceError?
        var replaceBatches: [ReplaceBatch] = []
        var restoreCalls: [[TaskID]] = []
        var pendingInterleave: (@Sendable ([ToDoSprint.Task]) -> [ToDoSprint.Task])?
        var subscribers: [UUID: Subscriber] = [:]
    }

    private let state: Mutex<State>
    private let eventLog: FakeEventLog?

    init(tasks: [ToDoSprint.Task] = [], eventLog: FakeEventLog? = nil) {
        state = Mutex(State(stored: tasks))
        self.eventLog = eventLog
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
    func failReplace(with error: PersistenceError?) { state.withLock { $0.replaceError = error } }
    func failRestore(with error: PersistenceError?) { state.withLock { $0.restoreError = error } }

    /// Every `replaceIfUnchanged` call, oldest first.
    var replaceBatches: [ReplaceBatch] { state.withLock { $0.replaceBatches } }
    /// The `replaceIfUnchanged` calls that asked to replace at least one task.
    var nonEmptyReplaceBatches: [ReplaceBatch] { replaceBatches.filter { !$0.ids.isEmpty } }
    var restoreCalls: [[TaskID]] { state.withLock { $0.restoreCalls } }

    func storedTask(_ id: TaskID) -> ToDoSprint.Task? {
        storedTasks.first { $0.id == id }
    }

    /// The next `replaceIfUnchanged` first applies `change` to the stored tasks (as if the user wrote
    /// a moment earlier; emitted to subscribers), then compares. Applies once.
    func interleaveBeforeNextReplace(_ change: @escaping @Sendable ([ToDoSprint.Task]) -> [ToDoSprint.Task]) {
        state.withLock { $0.pendingInterleave = change }
    }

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

    /// Upsert with the same ids: an existing task is overwritten in place, a missing one appended.
    func restore(_ tasks: [ToDoSprint.Task]) async throws {
        let error = state.withLock { state -> PersistenceError? in
            state.restoreCalls.append(tasks.map(\.id))
            if let error = state.restoreError { return error }
            for task in tasks {
                if let index = state.stored.firstIndex(where: { $0.id == task.id }) {
                    state.stored[index] = task
                } else {
                    state.stored.append(task)
                }
            }
            return nil
        }
        if let error { throw error }
        broadcast()
    }

    /// Writes each `updated` whose stored task equals `expected`; the others (a missing task too) are
    /// skipped and returned. A failure writes nothing.
    func replaceIfUnchanged(_ replacements: [TaskReplacement]) async throws -> Set<TaskID> {
        eventLog?.append(.replaceIfUnchanged)
        let interleave = state.withLock { state -> (@Sendable ([ToDoSprint.Task]) -> [ToDoSprint.Task])? in
            defer { state.pendingInterleave = nil }
            return state.pendingInterleave
        }
        if let interleave {
            state.withLock { $0.stored = interleave($0.stored) }
            broadcast()
        }
        let ids = replacements.map(\.updated.id)
        let result = state.withLock { state -> Result<Set<TaskID>, PersistenceError> in
            if let error = state.replaceError {
                state.replaceBatches.append(ReplaceBatch(ids: ids, skipped: nil))
                return .failure(error)
            }
            var skipped: Set<TaskID> = []
            var written = state.stored
            for replacement in replacements {
                guard let index = written.firstIndex(where: { $0.id == replacement.expected.id }),
                      written[index] == replacement.expected
                else {
                    skipped.insert(replacement.updated.id)
                    continue
                }
                written[index] = replacement.updated
            }
            state.stored = written
            state.replaceBatches.append(ReplaceBatch(ids: ids, skipped: skipped))
            return .success(skipped)
        }
        switch result {
        case .failure(let error):
            throw error
        case .success(let skipped):
            broadcast()
            return skipped
        }
    }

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
