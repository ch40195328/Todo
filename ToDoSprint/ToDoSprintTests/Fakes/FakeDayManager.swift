import Foundation
import Synchronization
@testable import ToDoSprint

/// `DayManager` with a manual today. Never reads the real clock.
/// Iteration 3 (Track A): `moveTo(_:)` emits the new day on `dayUpdates()` (midnight, a return from
/// the background, a clock change); the evaluation issue is held in memory and every
/// `setEvaluationIssue` call is recorded (SP TSD 4.2, 10).
final class FakeDayManager: DayManager {
    private struct State {
        var today: CalendarDay
        var now: Date
        var appDidBecomeActiveCount = 0
        var dayContinuations: [UUID: AsyncStream<CalendarDay>.Continuation] = [:]
        var issue: DayEvaluationIssue?
        var issueCalls: [DayEvaluationIssue?] = []
        var issueContinuations: [UUID: AsyncStream<DayEvaluationIssue?>.Continuation] = [:]
    }

    private let state: Mutex<State>

    init(today: CalendarDay, now: Date = Date(timeIntervalSince1970: 0)) {
        state = Mutex(State(today: today, now: now))
    }

    // MARK: Test controls

    /// Changes today without emitting (the iteration 0 behaviour).
    func setToday(_ day: CalendarDay) {
        state.withLock { $0.today = day }
    }

    /// Changes today and emits it on every `dayUpdates()` stream when it differs.
    func moveTo(_ day: CalendarDay) {
        let continuations = state.withLock { state -> [AsyncStream<CalendarDay>.Continuation] in
            let changed = state.today != day
            state.today = day
            return changed ? Array(state.dayContinuations.values) : []
        }
        for continuation in continuations { continuation.yield(day) }
    }

    var appDidBecomeActiveCount: Int { state.withLock { $0.appDidBecomeActiveCount } }
    var daySubscriberCount: Int { state.withLock { $0.dayContinuations.count } }

    /// The issue held now.
    var evaluationIssue: DayEvaluationIssue? { state.withLock { $0.issue } }
    /// Every `setEvaluationIssue` call, oldest first.
    var evaluationIssueCalls: [DayEvaluationIssue?] { state.withLock { $0.issueCalls } }
    /// True if any call set a non-nil issue.
    var everSetAnIssue: Bool { evaluationIssueCalls.contains { $0 != nil } }

    // MARK: DayManager

    func now() -> Date {
        state.withLock { $0.now }
    }

    func today() -> CalendarDay {
        state.withLock { $0.today }
    }

    /// Today, then each new day from `moveTo(_:)`.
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

    func appDidBecomeActive() async {
        state.withLock { $0.appDidBecomeActiveCount += 1 }
    }

    func setEvaluationIssue(_ issue: DayEvaluationIssue?) async {
        let continuations = state.withLock { state -> [AsyncStream<DayEvaluationIssue?>.Continuation] in
            state.issueCalls.append(issue)
            let changed = state.issue != issue
            state.issue = issue
            return changed ? Array(state.issueContinuations.values) : []
        }
        for continuation in continuations { continuation.yield(issue) }
    }

    /// The current issue, then on change; equal consecutive values dropped.
    func evaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?> {
        let (stream, continuation) = AsyncStream<DayEvaluationIssue?>.makeStream()
        let id = UUID()
        let current = state.withLock { state -> DayEvaluationIssue? in
            state.issueContinuations[id] = continuation
            return state.issue
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { state in state.issueContinuations[id] = nil }
        }
        continuation.yield(current)
        return stream
    }
}
