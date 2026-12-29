import Foundation

/// A system time event that may change today's date (SP AC-42). TSD SP 4.1.
enum TimeChange: Hashable, Sendable {
    case calendarDayChanged
    case clockChanged
    case timeZoneChanged
}

/// Thin wrapper over the system time notifications. No logic. TSD SP 4.1.
protocol TimeChangeService: Sendable {
    /// One event per notification; one continuation per call, removed on termination.
    func timeChanges() -> AsyncStream<TimeChange>
}

/// Wraps `.NSCalendarDayChanged`, `.NSSystemClockDidChange` and `.NSSystemTimeZoneDidChange`.
final class SystemTimeChangeService: TimeChangeService {
    init() {}

    func timeChanges() -> AsyncStream<TimeChange> {
        fatalError("Iteration 1 stub")
    }
}
