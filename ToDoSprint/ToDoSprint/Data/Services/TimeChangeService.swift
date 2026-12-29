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
    private static let events: [(name: Notification.Name, change: TimeChange)] = [
        (.NSCalendarDayChanged, .calendarDayChanged),
        (.NSSystemClockDidChange, .clockChanged),
        (.NSSystemTimeZoneDidChange, .timeZoneChanged),
    ]

    private let center: NotificationCenter

    /// `center` is the system default in the app; tests may pass their own.
    init(center: NotificationCenter = .default) {
        self.center = center
    }

    func timeChanges() -> AsyncStream<TimeChange> {
        let (stream, continuation) = AsyncStream<TimeChange>.makeStream()
        let center = self.center
        let listener = _Concurrency.Task {
            await withTaskGroup(of: Void.self) { group in
                for event in Self.events {
                    group.addTask {
                        for await _ in center.notifications(named: event.name) {
                            continuation.yield(event.change)
                        }
                    }
                }
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in listener.cancel() }
        return stream
    }
}
