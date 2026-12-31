import Foundation
import Synchronization
@testable import ToDoSprint

/// In-memory `TaskManager` for the Track 1 bucket tests (BT TSD 4.2, iteration 1 subset).
/// `taskUpdates()` emits the current value then after every write. Operations can be made to fail;
/// a failing write changes nothing. Every call is recorded.
final class FakeTaskManagerForBuckets: TaskManager {
    enum Call: Equatable {
        case tasks
        case task(TaskID)
        case tasksInBucket(BucketID)
        case insert(Task)
        case update(Task)
        case delete([TaskID])

        var isWrite: Bool {
            switch self {
            case .insert, .update, .delete: true
            default: false
            }
        }
    }

    enum Operation: Hashable {
        case read, insert, update, delete
    }

    private struct State {
        var tasks: [Task]
        var calls: [Call] = []
        var failures: [Operation: PersistenceError] = [:]
        var continuations: [UUID: AsyncStream<[Task]>.Continuation] = [:]
    }

    private let state: Mutex<State>

    init(tasks: [Task] = []) {
        state = Mutex(State(tasks: tasks))
    }

    // MARK: Test controls

    var storedTasks: [Task] { state.withLock { $0.tasks } }
    var calls: [Call] { state.withLock { $0.calls } }
    var writeCalls: [Call] { calls.filter(\.isWrite) }

    func fail(_ operation: Operation, with error: PersistenceError?) {
        state.withLock { $0.failures[operation] = error }
    }

    /// A change written elsewhere (for example a task created in the editor): replaces the tasks and emits.
    func setTasks(_ tasks: [Task]) {
        let continuations = state.withLock { state -> [AsyncStream<[Task]>.Continuation] in
            state.tasks = tasks
            return Array(state.continuations.values)
        }
        for continuation in continuations { continuation.yield(tasks) }
    }

    // MARK: TaskManager

    func tasks() async throws -> [Task] {
        try read(.tasks) { $0 }
    }

    func taskUpdates() -> AsyncStream<[Task]> {
        let (stream, continuation) = AsyncStream<[Task]>.makeStream()
        let id = UUID()
        let current = state.withLock { state -> [Task] in
            state.continuations[id] = continuation
            return state.tasks
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { state in state.continuations[id] = nil }
        }
        continuation.yield(current)
        return stream
    }

    func task(_ id: TaskID) async throws -> Task? {
        try read(.task(id)) { tasks in tasks.first { $0.id == id } }
    }

    func tasks(inBucket id: BucketID) async throws -> [Task] {
        try read(.tasksInBucket(id)) { tasks in tasks.filter { $0.bucketID == id } }
    }

    func insert(_ task: Task) async throws {
        try write(.insert(task), operation: .insert) { $0.append(task) }
    }

    func update(_ task: Task) async throws {
        try write(.update(task), operation: .update) { tasks in
            if let index = tasks.firstIndex(where: { $0.id == task.id }) { tasks[index] = task }
        }
    }

    func delete(_ ids: [TaskID]) async throws {
        try write(.delete(ids), operation: .delete) { tasks in
            tasks.removeAll { ids.contains($0.id) }
        }
    }

    /// Iteration 2 stub compile fix: updates each task in turn (no new call case recorded).
    func update(_ tasks: [Task]) async throws {
        for task in tasks { try await update(task) }
    }

    /// Iteration 2 stub compile fix: no-op.
    func restore(_ tasks: [Task]) async throws {}

    // MARK: Private

    private func read<Value>(_ call: Call, _ body: ([Task]) -> Value) throws -> Value {
        try state.withLock { state throws -> Value in
            state.calls.append(call)
            if let error = state.failures[.read] { throw error }
            return body(state.tasks)
        }
    }

    private func write(_ call: Call, operation: Operation, _ change: (inout [Task]) -> Void) throws {
        let (after, continuations) = try state.withLock { state throws -> ([Task], [AsyncStream<[Task]>.Continuation]) in
            state.calls.append(call)
            if let error = state.failures[operation] { throw error }
            change(&state.tasks)
            return (state.tasks, Array(state.continuations.values))
        }
        for continuation in continuations { continuation.yield(after) }
    }
}
