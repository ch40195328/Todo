import Foundation
import Synchronization

/// Today's date and its changes, and the in-memory day-evaluation issue. TSD SP 4.2.
/// Triggers that re-read the clock: a sleep to the next local midnight plus one second (AC-55),
/// any `TimeChangeService` event (AC-42), and `appDidBecomeActive()` (AC-54). Calls no Manager.
protocol DayManager: Sendable {
    func now() -> Date
    func today() -> CalendarDay
    /// The current day, then each time it differs from the last value. One continuation per call,
    /// removed on termination.
    func dayUpdates() -> AsyncStream<CalendarDay>
    /// Re-reads the clock; emits on `dayUpdates()` if the day changed.
    func appDidBecomeActive() async
    /// EX TSD 4; in memory only. Nil clears it.
    func setEvaluationIssue(_ issue: DayEvaluationIssue?) async
    /// The current value, then on change; equal consecutive values dropped. One continuation per call.
    func evaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?>
}

/// The midnight timer and the time-change listener run only while `dayUpdates()` has subscribers,
/// so nothing sleeps or listens when no screen follows the day.
final class DefaultDayManager: DayManager {
    private struct State {
        var subscribers = StreamSubscribers<CalendarDay>()
        var subscriberCount = 0
        var listener: _Concurrency.Task<Void, Never>?
        var timer: _Concurrency.Task<Void, Never>?
    }

    private let clock: any ClockService
    private let timeChangeService: any TimeChangeService
    private let state = Mutex(State())
    private let issues = EvaluationIssueStore()

    /// `timeChangeService` defaults to the system one so iteration 0 call sites keep compiling;
    /// `AppComposer` passes it explicitly.
    init(clock: any ClockService, timeChangeService: any TimeChangeService = SystemTimeChangeService()) {
        self.clock = clock
        self.timeChangeService = timeChangeService
    }

    func now() -> Date {
        clock.now()
    }

    /// The civil day of `now()` in the clock calendar's (current) time zone.
    func today() -> CalendarDay {
        CalendarDay(date: clock.now(), calendar: clock.calendar)
    }

    func dayUpdates() -> AsyncStream<CalendarDay> {
        let (stream, continuation) = AsyncStream<CalendarDay>.makeStream()
        let id = UUID()
        let current = today()
        let isFirst = state.withLock { state in
            state.subscribers.add(id, continuation, current: current)
            state.subscriberCount += 1
            return state.subscriberCount == 1
        }
        continuation.onTermination = { [weak self] _ in self?.removeSubscriber(id) }
        if isFirst {
            startListening()
        }
        return stream
    }

    func appDidBecomeActive() async {
        rereadDay()
        rearmMidnightTimer()
    }

    func setEvaluationIssue(_ issue: DayEvaluationIssue?) async {
        issues.set(issue)
    }

    func evaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?> {
        issues.updates()
    }

    // MARK: - Triggers

    /// Sends today to every subscriber whose last value differs.
    private func rereadDay() {
        let day = today()
        state.withLock { $0.subscribers.send(day) }
    }

    private func startListening() {
        let changes = timeChangeService.timeChanges()
        let listener = _Concurrency.Task { [weak self] in
            for await _ in changes {
                self?.rereadDay()
                self?.rearmMidnightTimer()
            }
        }
        let (previous, isFollowed) = state.withLock { state in
            let previous = state.listener
            state.listener = listener
            return (previous, state.subscriberCount > 0)
        }
        previous?.cancel()
        guard isFollowed else {
            listener.cancel()
            return
        }
        rearmMidnightTimer()
    }

    /// Replaces the midnight timer with one armed from the clock's current time.
    private func rearmMidnightTimer() {
        let timer = _Concurrency.Task<Void, Never> { [weak self] in
            guard let self else { return }
            await self.runMidnightTimer()
        }
        let (previous, isFollowed) = state.withLock { state in
            let previous = state.timer
            state.timer = timer
            return (previous, state.subscriberCount > 0)
        }
        previous?.cancel()
        if !isFollowed {
            timer.cancel()
        }
    }

    /// Sleeps to the next local midnight plus one second, re-reads the day, and re-arms.
    private func runMidnightTimer() async {
        while !_Concurrency.Task.isCancelled {
            do {
                try await clock.sleep(for: durationToNextMidnight())
            } catch {
                return
            }
            rereadDay()
            await _Concurrency.Task.yield()
        }
    }

    private func durationToNextMidnight() -> Duration {
        let calendar = clock.calendar
        let now = clock.now()
        let startOfToday = calendar.startOfDay(for: now)
        let nextMidnight = calendar.date(byAdding: .day, value: 1, to: startOfToday)
            ?? now.addingTimeInterval(24 * 60 * 60)
        let seconds = max(nextMidnight.timeIntervalSince(now), 0) + 1
        return .milliseconds(Int64((seconds * 1000).rounded(.up)))
    }

    private func removeSubscriber(_ id: UUID) {
        let stopped = state.withLock { state -> [_Concurrency.Task<Void, Never>] in
            state.subscribers.remove(id)
            state.subscriberCount -= 1
            guard state.subscriberCount == 0 else { return [] }
            defer {
                state.listener = nil
                state.timer = nil
            }
            return [state.listener, state.timer].compactMap { $0 }
        }
        stopped.forEach { $0.cancel() }
    }
}
