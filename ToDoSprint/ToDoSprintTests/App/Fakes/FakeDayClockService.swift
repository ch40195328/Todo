import Foundation
import Synchronization
@testable import ToDoSprint

/// `ClockService` whose time the test sets by hand. `sleep(for:)` records the requested duration and
/// suspends until the test calls `fireSleeps()` (as if that time had passed) or the sleeping task is
/// cancelled. So each DayManager trigger (midnight timer, time change, foreground) can be tested alone.
final class FakeDayClockService: ClockService {
    private struct State {
        var now: Date
        var calendar: Calendar
        var requested: [Duration] = []
        var sleepers: [UUID: CheckedContinuation<Void, any Error>] = [:]
    }

    private let state: Mutex<State>

    init(now: Date, calendar: Calendar) {
        state = Mutex(State(now: now, calendar: calendar))
    }

    // MARK: Test controls

    func setNow(_ date: Date) {
        state.withLock { $0.now = date }
    }

    func setCalendar(_ calendar: Calendar) {
        state.withLock { $0.calendar = calendar }
    }

    /// Every duration passed to `sleep(for:)`, oldest first.
    var requestedSleeps: [Duration] { state.withLock { $0.requested } }
    var pendingSleepCount: Int { state.withLock { $0.sleepers.count } }

    /// Ends every pending sleep normally.
    func fireSleeps() {
        let sleepers = state.withLock { state -> [CheckedContinuation<Void, any Error>] in
            let all = Array(state.sleepers.values)
            state.sleepers = [:]
            return all
        }
        for sleeper in sleepers { sleeper.resume() }
    }

    // MARK: ClockService

    func now() -> Date {
        state.withLock { $0.now }
    }

    var calendar: Calendar {
        state.withLock { $0.calendar }
    }

    func sleep(for duration: Duration) async throws {
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
                let cancelledAlready = state.withLock { state -> Bool in
                    state.requested.append(duration)
                    if _Concurrency.Task.isCancelled { return true }
                    state.sleepers[id] = continuation
                    return false
                }
                if cancelledAlready { continuation.resume(throwing: CancellationError()) }
            }
        } onCancel: {
            let sleeper = state.withLock { $0.sleepers.removeValue(forKey: id) }
            sleeper?.resume(throwing: CancellationError())
        }
    }
}
