import Foundation

/// Today's date. Iteration 0 subset of TSD SP 4.2 (no streams, no midnight timer yet).
protocol DayManager: Sendable {
    func now() -> Date
    func today() -> CalendarDay
}

final class DefaultDayManager: DayManager {
    private let clock: any ClockService

    init(clock: any ClockService) {
        self.clock = clock
    }

    func now() -> Date {
        clock.now()
    }

    /// The civil day of `now()` in the clock calendar's (current) time zone.
    func today() -> CalendarDay {
        CalendarDay(date: clock.now(), calendar: clock.calendar)
    }
}
