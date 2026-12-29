import Foundation
import Synchronization
@testable import ToDoSprint

/// `DayManager` with a manual today. Never reads the real clock.
final class FakeDayManager: DayManager {
    private struct State {
        var today: CalendarDay
        var now: Date
    }

    private let state: Mutex<State>

    init(today: CalendarDay, now: Date = Date(timeIntervalSince1970: 0)) {
        state = Mutex(State(today: today, now: now))
    }

    func setToday(_ day: CalendarDay) {
        state.withLock { $0.today = day }
    }

    func now() -> Date {
        state.withLock { $0.now }
    }

    func today() -> CalendarDay {
        state.withLock { $0.today }
    }

    /// Iteration 1 stub conformance: today once, no later changes.
    func dayUpdates() -> AsyncStream<CalendarDay> {
        let (stream, continuation) = AsyncStream<CalendarDay>.makeStream()
        continuation.yield(today())
        return stream
    }

    func appDidBecomeActive() async {}
}
