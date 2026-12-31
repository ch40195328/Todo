import Foundation
import Synchronization
@testable import ToDoSprint

/// In-memory `SprintManager` with the protocol's contract: `startFirstSprint` inserts only if none
/// exists, `scheduleUpdates` emits the current value then each change, equal values dropped.
/// Iteration 3 (Track A): `replaceSchedule(expected:with:)` is a real compare-and-set (SP TSD 4.3, 9.3):
/// it writes only when the stored schedule equals `expected`. A test can make it fail, or change the
/// stored schedule just before the next compare (a write made elsewhere during an evaluation).
/// Iteration 4 (Track A): the wrap-up card memory (SC TSD 5) is real: `setWrapUpCardMemory` is a plain
/// set, `replaceWrapUpCardMemory` a compare-and-set, `wrapUpCardMemoryUpdates` emits the current value then
/// each change with equal values dropped. Each can be made to fail; a user action can be interleaved
/// right before the recorder's compare.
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

        // Wrap-up card memory (iteration 4, Track A).
        var cardMemory: WrapUpCardMemory?
        var cardReadError: PersistenceError?
        var setCardError: PersistenceError?
        var replaceCardError: PersistenceError?
        var setCardCalls: [WrapUpCardMemory] = []
        var cardReplacements: [CardReplacement] = []
        var pendingCardInterleave: WrapUpCardMemory??
        var cardSubscribers: [UUID: CardSubscriber] = [:]
    }

    /// One `replaceWrapUpCardMemory` call and whether it wrote.
    struct CardReplacement: Equatable, Sendable {
        let expected: WrapUpCardMemory?
        let updated: WrapUpCardMemory
        let written: Bool
    }

    private struct CardSubscriber {
        let continuation: AsyncStream<WrapUpCardMemory?>.Continuation
        var last: WrapUpCardMemory??
    }

    private enum StartOutcome {
        case failed(PersistenceError)
        case inserted(SprintSchedule, [AsyncStream<SprintSchedule?>.Continuation])
        case existing(SprintSchedule)
    }

    private let state: Mutex<State>
    private let eventLog: FakeEventLog?

    init(schedule: SprintSchedule? = nil, eventLog: FakeEventLog? = nil, cardMemory: WrapUpCardMemory? = nil) {
        var initial = State(stored: schedule)
        initial.cardMemory = cardMemory
        state = Mutex(initial)
        self.eventLog = eventLog
    }

    // MARK: Card memory test controls (iteration 4, Track A)

    /// The card memory held now.
    var storedCardMemory: WrapUpCardMemory? { state.withLock { $0.cardMemory } }
    /// Every `setWrapUpCardMemory` call (user actions), failed ones included.
    var setCardMemoryCalls: [WrapUpCardMemory] { state.withLock { $0.setCardCalls } }
    /// Every `replaceWrapUpCardMemory` call (the recorder), failed and lost ones included.
    var cardReplacements: [CardReplacement] { state.withLock { $0.cardReplacements } }
    /// The `replaceWrapUpCardMemory` calls that wrote.
    var writtenCardReplacements: [CardReplacement] { cardReplacements.filter(\.written) }
    /// Every card memory write attempt (set or replace).
    var cardWriteAttemptCount: Int { state.withLock { $0.setCardCalls.count + $0.cardReplacements.count } }
    var cardMemorySubscriberCount: Int { state.withLock { $0.cardSubscribers.count } }

    func failCardMemoryRead(with error: PersistenceError?) {
        state.withLock { $0.cardReadError = error }
    }

    /// `setWrapUpCardMemory` throws this (writing nothing) until set back to nil.
    func failSetCardMemory(with error: PersistenceError?) {
        state.withLock { $0.setCardError = error }
    }

    /// `replaceWrapUpCardMemory` throws this (writing nothing) until set back to nil.
    func failReplaceCardMemory(with error: PersistenceError?) {
        state.withLock { $0.replaceCardError = error }
    }

    /// The next `replaceWrapUpCardMemory` first stores `memory` (as if a user action wrote a moment
    /// earlier, emitted to subscribers), then compares. Applies once.
    func interleaveBeforeNextCardReplace(_ memory: WrapUpCardMemory?) {
        state.withLock { $0.pendingCardInterleave = .some(memory) }
    }

    /// Simulates a card memory write made elsewhere; emitted to subscribers whose last value differs.
    func setCardMemory(_ memory: WrapUpCardMemory?) {
        state.withLock { $0.cardMemory = memory }
        broadcastCardMemory()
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

    // MARK: SprintManager card memory (SC TSD 5)

    func wrapUpCardMemory() async throws -> WrapUpCardMemory? {
        let (error, memory) = state.withLock { ($0.cardReadError, $0.cardMemory) }
        if let error { throw error }
        return memory
    }

    /// The current value, then after every write; equal consecutive values dropped per subscriber.
    func wrapUpCardMemoryUpdates() -> AsyncStream<WrapUpCardMemory?> {
        let (stream, continuation) = AsyncStream<WrapUpCardMemory?>.makeStream()
        let id = UUID()
        let current = state.withLock { state -> WrapUpCardMemory? in
            state.cardSubscribers[id] = CardSubscriber(continuation: continuation, last: .some(state.cardMemory))
            return state.cardMemory
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { state in state.cardSubscribers[id] = nil }
        }
        continuation.yield(current)
        return stream
    }

    /// A plain set: latest wins.
    func setWrapUpCardMemory(_ memory: WrapUpCardMemory) async throws {
        let error = state.withLock { state -> PersistenceError? in
            state.setCardCalls.append(memory)
            if let error = state.setCardError { return error }
            state.cardMemory = memory
            return nil
        }
        if let error { throw error }
        broadcastCardMemory()
    }

    /// Compare-and-set: writes `updated` only when the stored memory equals `expected`.
    func replaceWrapUpCardMemory(expected: WrapUpCardMemory?, with updated: WrapUpCardMemory) async throws -> Bool {
        let interleaved = state.withLock { state -> Bool in
            guard let pending = state.pendingCardInterleave else { return false }
            state.pendingCardInterleave = nil
            state.cardMemory = pending
            return true
        }
        if interleaved { broadcastCardMemory() }
        let (error, written) = state.withLock { state -> (PersistenceError?, Bool) in
            if let error = state.replaceCardError {
                state.cardReplacements.append(CardReplacement(expected: expected, updated: updated, written: false))
                return (error, false)
            }
            let matches = state.cardMemory == expected
            state.cardReplacements.append(CardReplacement(expected: expected, updated: updated, written: matches))
            if matches { state.cardMemory = updated }
            return (nil, matches)
        }
        if let error { throw error }
        if written { broadcastCardMemory() }
        return written
    }

    // MARK: Private

    private func broadcastCardMemory() {
        let pending = state.withLock { state -> [(AsyncStream<WrapUpCardMemory?>.Continuation, WrapUpCardMemory?)] in
            var result: [(AsyncStream<WrapUpCardMemory?>.Continuation, WrapUpCardMemory?)] = []
            let value = state.cardMemory
            for (id, subscriber) in state.cardSubscribers where subscriber.last != .some(value) {
                result.append((subscriber.continuation, value))
                state.cardSubscribers[id]?.last = .some(value)
            }
            return result
        }
        for (continuation, value) in pending { continuation.yield(value) }
    }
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
