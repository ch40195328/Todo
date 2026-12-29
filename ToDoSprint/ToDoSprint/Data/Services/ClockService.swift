import Foundation

/// Thin wrapper over the system clock. No logic. TSD BT 4.1.
protocol ClockService: Sendable {
    func now() -> Date
    /// Current, autoupdating time zone.
    var calendar: Calendar { get }
    func sleep(for duration: Duration) async throws
}

final class SystemClockService: ClockService {
    init() {}

    func now() -> Date {
        Date()
    }

    var calendar: Calendar {
        Calendar.autoupdatingCurrent
    }

    func sleep(for duration: Duration) async throws {
        try await _Concurrency.Task.sleep(for: duration)
    }
}
