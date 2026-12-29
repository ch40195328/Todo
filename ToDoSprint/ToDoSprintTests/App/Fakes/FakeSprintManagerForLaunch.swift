import Foundation
import Synchronization
@testable import ToDoSprint

/// In-memory `SprintManager` for the Track 1 launch and day-change tests (iteration 0 protocol).
/// `scheduleUpdates` emits the current value then each change. `schedule()` can be made to fail.
final class FakeSprintManagerForLaunch: SprintManager {
    private struct State {
        var stored: SprintSchedule?
        var scheduleError: PersistenceError?
        var continuations: [UUID: AsyncStream<SprintSchedule?>.Continuation] = [:]
    }

    private let state: Mutex<State>

    init(schedule: SprintSchedule?) {
        state = Mutex(State(stored: schedule))
    }

    func failSchedule(with error: PersistenceError?) {
        state.withLock { $0.scheduleError = error }
    }

    func schedule() async throws -> SprintSchedule? {
        try state.withLock { state throws -> SprintSchedule? in
            if let error = state.scheduleError { throw error }
            return state.stored
        }
    }

    func scheduleUpdates() -> AsyncStream<SprintSchedule?> {
        let (stream, continuation) = AsyncStream<SprintSchedule?>.makeStream()
        let id = UUID()
        let current = state.withLock { state -> SprintSchedule? in
            state.continuations[id] = continuation
            return state.stored
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { state in state.continuations[id] = nil }
        }
        continuation.yield(current)
        return stream
    }

    func startFirstSprint(_ schedule: SprintSchedule) async throws -> SprintSchedule {
        let (result, continuations) = state.withLock { state -> (SprintSchedule, [AsyncStream<SprintSchedule?>.Continuation]) in
            if let existing = state.stored { return (existing, []) }
            state.stored = schedule
            return (schedule, Array(state.continuations.values))
        }
        for continuation in continuations { continuation.yield(result) }
        return result
    }
}
