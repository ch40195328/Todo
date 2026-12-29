import Foundation
import Synchronization
@testable import ToDoSprint

/// In-memory `SprintManager` with the protocol's contract: `startFirstSprint` inserts only if none
/// exists, `scheduleUpdates` emits the current value then each change, equal values dropped.
final class FakeSprintManager: SprintManager {
    private struct State {
        var stored: SprintSchedule?
        var startFirstSprintCalls: [SprintSchedule] = []
        var startFirstSprintError: PersistenceError?
        var scheduleError: PersistenceError?
        var continuations: [UUID: AsyncStream<SprintSchedule?>.Continuation] = [:]
    }

    private enum StartOutcome {
        case failed(PersistenceError)
        case inserted(SprintSchedule, [AsyncStream<SprintSchedule?>.Continuation])
        case existing(SprintSchedule)
    }

    private let state: Mutex<State>

    init(schedule: SprintSchedule? = nil) {
        state = Mutex(State(stored: schedule))
    }

    // MARK: Test controls

    var storedSchedule: SprintSchedule? { state.withLock { $0.stored } }
    var startFirstSprintCalls: [SprintSchedule] { state.withLock { $0.startFirstSprintCalls } }

    func failStartFirstSprint(with error: PersistenceError?) {
        state.withLock { $0.startFirstSprintError = error }
    }

    func failSchedule(with error: PersistenceError?) {
        state.withLock { $0.scheduleError = error }
    }

    /// Simulates a change written elsewhere (another writer, a rollover). Equal values are not emitted.
    func setSchedule(_ schedule: SprintSchedule?) {
        let continuations = state.withLock { state -> [AsyncStream<SprintSchedule?>.Continuation] in
            guard state.stored != schedule else { return [] }
            state.stored = schedule
            return Array(state.continuations.values)
        }
        for continuation in continuations { continuation.yield(schedule) }
    }

    // MARK: SprintManager

    func schedule() async throws -> SprintSchedule? {
        let (error, stored) = state.withLock { ($0.scheduleError, $0.stored) }
        if let error { throw error }
        return stored
    }

    func scheduleUpdates() -> AsyncStream<SprintSchedule?> {
        let (stream, continuation) = AsyncStream<SprintSchedule?>.makeStream()
        let id = UUID()
        let current = state.withLock { state -> SprintSchedule? in
            state.continuations[id] = continuation
            return state.stored
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { state in
                state.continuations[id] = nil
            }
        }
        continuation.yield(current)
        return stream
    }

    func startFirstSprint(_ schedule: SprintSchedule) async throws -> SprintSchedule {
        let outcome = state.withLock { state -> StartOutcome in
            state.startFirstSprintCalls.append(schedule)
            if let error = state.startFirstSprintError { return .failed(error) }
            if let existing = state.stored { return .existing(existing) }
            state.stored = schedule
            return .inserted(schedule, Array(state.continuations.values))
        }
        switch outcome {
        case .failed(let error):
            throw error
        case .existing(let existing):
            return existing
        case .inserted(let inserted, let continuations):
            for continuation in continuations { continuation.yield(inserted) }
            return inserted
        }
    }
}
