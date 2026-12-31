import Foundation
import Synchronization
@testable import ToDoSprint

/// In-memory `SprintManager` for the iteration 4 Track B (planning) tests: `scheduleUpdates` emits the
/// current value, then each change (equal values dropped); `replaceSchedule` is a real compare-and-set.
/// Schedule writes are counted, so a test can prove planning never writes the schedule (PL AC-11, AC-13).
/// Card memory uses the test-target defaults (`IterationFourCompat`): planning never writes card state.
final class FakeSprintManagerForPlanning: SprintManager {
    private struct State {
        var stored: SprintSchedule?
        var replaceCalls = 0
        var startCalls = 0
        var continuations: [UUID: AsyncStream<SprintSchedule?>.Continuation] = [:]
    }

    private let state: Mutex<State>

    init(schedule: SprintSchedule?) {
        state = Mutex(State(stored: schedule))
    }

    var storedSchedule: SprintSchedule? { state.withLock { $0.stored } }
    var replaceCalls: Int { state.withLock { $0.replaceCalls } }
    var startCalls: Int { state.withLock { $0.startCalls } }

    /// A change written elsewhere (for example the day evaluation run by the app's day loop).
    func setSchedule(_ schedule: SprintSchedule?) {
        let continuations = state.withLock { state -> [AsyncStream<SprintSchedule?>.Continuation] in
            guard state.stored != schedule else { return [] }
            state.stored = schedule
            return Array(state.continuations.values)
        }
        for continuation in continuations { continuation.yield(schedule) }
    }

    func schedule() async throws -> SprintSchedule? {
        storedSchedule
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
        state.withLock { $0.startCalls += 1 }
        if let existing = storedSchedule { return existing }
        setSchedule(schedule)
        return schedule
    }

    func replaceSchedule(expected: SprintSchedule, with updated: SprintSchedule) async throws -> Bool {
        let matches = state.withLock { state -> Bool in
            state.replaceCalls += 1
            return state.stored == expected
        }
        guard matches else { return false }
        setSchedule(updated)
        return true
    }
}

/// `DayManager` with a manual today for the planning tests. `setToday` emits on every `dayUpdates()`
/// subscriber when the day differs (local midnight or a return from the background). Never reads the
/// real clock.
final class FakeDayManagerForPlanning: DayManager {
    private struct State {
        var today: CalendarDay
        var now: Date
        var issue: DayEvaluationIssue?
        var dayContinuations: [UUID: AsyncStream<CalendarDay>.Continuation] = [:]
    }

    private let state: Mutex<State>

    init(today: CalendarDay, now: Date) {
        state = Mutex(State(today: today, now: now))
    }

    func setToday(_ day: CalendarDay) {
        let continuations = state.withLock { state -> [AsyncStream<CalendarDay>.Continuation] in
            guard state.today != day else { return [] }
            state.today = day
            return Array(state.dayContinuations.values)
        }
        for continuation in continuations { continuation.yield(day) }
    }

    func now() -> Date { state.withLock { $0.now } }

    func today() -> CalendarDay { state.withLock { $0.today } }

    func dayUpdates() -> AsyncStream<CalendarDay> {
        let (stream, continuation) = AsyncStream<CalendarDay>.makeStream()
        let id = UUID()
        let current = state.withLock { state -> CalendarDay in
            state.dayContinuations[id] = continuation
            return state.today
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { state in state.dayContinuations[id] = nil }
        }
        continuation.yield(current)
        return stream
    }

    func appDidBecomeActive() async {}

    func setEvaluationIssue(_ issue: DayEvaluationIssue?) async {
        state.withLock { $0.issue = issue }
    }

    func evaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?> {
        let (stream, continuation) = AsyncStream<DayEvaluationIssue?>.makeStream()
        continuation.yield(state.withLock { $0.issue })
        return stream
    }
}

/// `TransientBarManager` for the planning tests: bars in memory with their windows, no timers.
/// `barUpdates()` emits the current bars, then after every change.
final class FakeTransientBarManagerForPlanning: TransientBarManager {
    private struct State {
        var bars: [TransientBar] = []
        var windows: [TransientBarID: TransientBarWindow] = [:]
        var continuations: [UUID: AsyncStream<[TransientBar]>.Continuation] = [:]
        var assistiveTechnologyRunning = false
        var endOnDataChangeCalls = 0
    }

    private let state = Mutex(State())

    init(assistiveTechnologyRunning: Bool = false) {
        state.withLock { $0.assistiveTechnologyRunning = assistiveTechnologyRunning }
    }

    var storedBars: [TransientBar] { state.withLock { $0.bars } }
    var storedKinds: [TransientBar.Kind] { storedBars.map(\.kind) }
    /// How often `recordDataChange()` reached the manager.
    var endOnDataChangeCalls: Int { state.withLock { $0.endOnDataChangeCalls } }

    func window(of id: TransientBarID) -> TransientBarWindow? {
        state.withLock { $0.windows[id] }
    }

    func setAssistiveTechnologyRunning(_ running: Bool) {
        state.withLock { $0.assistiveTechnologyRunning = running }
    }

    func show(_ bar: TransientBar, window: TransientBarWindow) async {
        change { state in
            state.bars.removeAll { $0.id == bar.id }
            state.bars.append(bar)
            state.windows[bar.id] = window
        }
    }

    func bar(_ id: TransientBarID) async -> TransientBar? {
        state.withLock { state in state.bars.first { $0.id == id } }
    }

    func bars() async -> [TransientBar] {
        storedBars
    }

    func dismiss(_ ids: [TransientBarID]) async {
        change { state in state.bars.removeAll { ids.contains($0.id) } }
    }

    func endBarsThatEndOnDataChange() async {
        change { state in
            state.endOnDataChangeCalls += 1
            let windows = state.windows
            state.bars.removeAll { windows[$0.id]?.endsOnDataChange ?? false }
        }
    }

    func barUpdates() -> AsyncStream<[TransientBar]> {
        let (stream, continuation) = AsyncStream<[TransientBar]>.makeStream()
        let id = UUID()
        let current = state.withLock { state -> [TransientBar] in
            state.continuations[id] = continuation
            return state.bars
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { state in state.continuations[id] = nil }
        }
        continuation.yield(current)
        return stream
    }

    func isAssistiveTechnologyRunning() async -> Bool {
        state.withLock { $0.assistiveTechnologyRunning }
    }

    private func change(_ body: (inout State) -> Void) {
        let (bars, continuations) = state.withLock { state in
            body(&state)
            return (state.bars, Array(state.continuations.values))
        }
        for continuation in continuations { continuation.yield(bars) }
    }
}
