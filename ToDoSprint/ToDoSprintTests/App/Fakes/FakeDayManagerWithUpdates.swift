import Foundation
import Synchronization
@testable import ToDoSprint

/// `DayManager` whose day the test moves by hand; `dayUpdates()` emits the current day, then each new day
/// (SP TSD 4.2). Records `appDidBecomeActive()` calls. Never reads the real clock.
/// (Track 1, iteration 1; the iteration 0 `FakeDayManager` stays as it is.)
final class FakeDayManagerWithUpdates: DayManager {
    private struct State {
        var today: CalendarDay
        var now: Date
        var appDidBecomeActiveCount = 0
        var continuations: [UUID: AsyncStream<CalendarDay>.Continuation] = [:]
    }

    private let state: Mutex<State>

    init(today: CalendarDay, now: Date) {
        state = Mutex(State(today: today, now: now))
    }

    // MARK: Test controls

    var appDidBecomeActiveCount: Int { state.withLock { $0.appDidBecomeActiveCount } }
    var subscriberCount: Int { state.withLock { $0.continuations.count } }

    /// Moves to `day` at instant `now`; emits on `dayUpdates()` when the day differs.
    func moveTo(_ day: CalendarDay, now: Date) {
        let continuations = state.withLock { state -> [AsyncStream<CalendarDay>.Continuation] in
            let changed = state.today != day
            state.today = day
            state.now = now
            return changed ? Array(state.continuations.values) : []
        }
        for continuation in continuations { continuation.yield(day) }
    }

    // MARK: DayManager

    func now() -> Date {
        state.withLock { $0.now }
    }

    func today() -> CalendarDay {
        state.withLock { $0.today }
    }

    func dayUpdates() -> AsyncStream<CalendarDay> {
        let (stream, continuation) = AsyncStream<CalendarDay>.makeStream()
        let id = UUID()
        let current = state.withLock { state -> CalendarDay in
            state.continuations[id] = continuation
            return state.today
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { state in state.continuations[id] = nil }
        }
        continuation.yield(current)
        return stream
    }

    func appDidBecomeActive() async {
        state.withLock { $0.appDidBecomeActiveCount += 1 }
    }
}
