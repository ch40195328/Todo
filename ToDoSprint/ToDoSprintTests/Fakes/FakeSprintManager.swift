import Foundation
import Synchronization
@testable import ToDoSprint

/// In-memory `SprintManager` with the protocol's contract: `startFirstSprint` inserts only if none
/// exists, `scheduleUpdates` emits the current value then each change, equal values dropped.
/// Iteration 3 (Track A): `replaceSchedule(expected:with:)` is a real compare-and-set (SP TSD 4.3, 9.3):
/// it writes only when the stored schedule equals `expected`. A test can make it fail, or change the
/// stored schedule just before the next compare (a write made elsewhere during an evaluation).
final class FakeSprintManager: SprintManager {
    /// One `replaceSchedule` call and whether it wrote.
    struct ScheduleReplacement: Equatable, Sendable {
        let expected: SprintSchedule
        let updated: SprintSchedule
        let written: Bool
    }

    private struct State {
        var stored: SprintSchedule?
        var startFirstSprintCalls: [SprintSchedule] = []
        var startFirstSprintError: PersistenceError?
        var scheduleError: PersistenceError?
        var replaceScheduleError: PersistenceError?
        var replaceScheduleCalls: [ScheduleReplacement] = []
        /// Applied to the stored value right before the next compare, then cleared.
        var pendingInterleave: SprintSchedule??
        var continuations: [UUID: AsyncStream<SprintSchedule?>.Continuation] = [:]
    }

    private enum StartOutcome {
        case failed(PersistenceError)
        case inserted(SprintSchedule, [AsyncStream<SprintSchedule?>.Continuation])
        case existing(SprintSchedule)
    }

    private let state: Mutex<State>
    private let eventLog: FakeEventLog?

    init(schedule: SprintSchedule? = nil, eventLog: FakeEventLog? = nil) {
        state = Mutex(State(stored: schedule))
        self.eventLog = eventLog
    }

    // MARK: Test controls

    var storedSchedule: SprintSchedule? { state.withLock { $0.stored } }
    var startFirstSprintCalls: [SprintSchedule] { state.withLock { $0.startFirstSprintCalls } }
    /// Every `replaceSchedule` call, failed ones included (with `written == false`).
    var replaceScheduleCalls: [ScheduleReplacement] { state.withLock { $0.replaceScheduleCalls } }
    /// The `replaceSchedule` calls that wrote.
    var writtenReplacements: [ScheduleReplacement] { replaceScheduleCalls.filter(\.written) }

    func failStartFirstSprint(with error: PersistenceError?) {
        state.withLock { $0.startFirstSprintError = error }
    }

    func failSchedule(with error: PersistenceError?) {
        state.withLock { $0.scheduleError = error }
    }

    /// `replaceSchedule` throws this (writing nothing) until set back to nil.
    func failReplaceSchedule(with error: PersistenceError?) {
        state.withLock { $0.replaceScheduleError = error }
    }

    /// The next `replaceSchedule` first stores `schedule` (as if written elsewhere a moment earlier,
    /// emitted to subscribers), then compares. Applies once.
    func interleaveBeforeNextReplace(_ schedule: SprintSchedule?) {
        state.withLock { $0.pendingInterleave = .some(schedule) }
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

    /// Compare-and-set: writes `updated` only when the stored schedule equals `expected`.
    func replaceSchedule(expected: SprintSchedule, with updated: SprintSchedule) async throws -> Bool {
        eventLog?.append(.replaceSchedule)
        let interleaved = applyPendingInterleave()
        let (error, written, continuations) = state.withLock { state
            -> (PersistenceError?, Bool, [AsyncStream<SprintSchedule?>.Continuation]) in
            if let error = state.replaceScheduleError {
                state.replaceScheduleCalls.append(ScheduleReplacement(expected: expected, updated: updated, written: false))
                return (error, false, [])
            }
            let matches = state.stored == expected
            state.replaceScheduleCalls.append(ScheduleReplacement(expected: expected, updated: updated, written: matches))
            guard matches else { return (nil, false, []) }
            let changed = state.stored != updated
            state.stored = updated
            return (nil, true, changed ? Array(state.continuations.values) : [])
        }
        if let interleaved {
            for continuation in interleaved.continuations { continuation.yield(interleaved.value) }
        }
        if let error { throw error }
        for continuation in continuations { continuation.yield(updated) }
        return written
    }

    // MARK: Private

    private struct Interleave {
        let value: SprintSchedule?
        let continuations: [AsyncStream<SprintSchedule?>.Continuation]
    }

    private func applyPendingInterleave() -> Interleave? {
        state.withLock { state -> Interleave? in
            guard let pending = state.pendingInterleave else { return nil }
            state.pendingInterleave = nil
            let changed = state.stored != pending
            state.stored = pending
            return changed ? Interleave(value: pending, continuations: Array(state.continuations.values)) : nil
        }
    }
}
