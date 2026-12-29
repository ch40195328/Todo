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
        fatalError("Iteration 0 stub")
    }

    var calendar: Calendar {
        fatalError("Iteration 0 stub")
    }

    func sleep(for duration: Duration) async throws {
        fatalError("Iteration 0 stub")
    }
}
