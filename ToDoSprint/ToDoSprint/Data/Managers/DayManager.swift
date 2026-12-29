import Foundation

/// Today's date and its changes. TSD SP 4.2, iteration 1 subset (no evaluation issue yet).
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
}

final class DefaultDayManager: DayManager {
    private let clock: any ClockService
    private let timeChangeService: any TimeChangeService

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
        fatalError("Iteration 1 stub")
    }

    func appDidBecomeActive() async {
        fatalError("Iteration 1 stub")
    }
}
