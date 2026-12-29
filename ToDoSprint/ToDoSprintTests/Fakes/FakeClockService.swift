import Foundation
import Synchronization
@testable import ToDoSprint

/// `ClockService` with a fixed instant and calendar. `sleep` returns at once.
final class FakeClockService: ClockService {
    private struct State {
        var now: Date
        var calendar: Calendar
    }

    private let state: Mutex<State>

    init(now: Date, calendar: Calendar) {
        state = Mutex(State(now: now, calendar: calendar))
    }

    func setNow(_ date: Date) {
        state.withLock { $0.now = date }
    }

    func now() -> Date {
        state.withLock { $0.now }
    }

    var calendar: Calendar {
        state.withLock { $0.calendar }
    }

    func sleep(for duration: Duration) async throws {
        try _Concurrency.Task.checkCancellation()
    }
}
