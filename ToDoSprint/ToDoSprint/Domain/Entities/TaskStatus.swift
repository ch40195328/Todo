import Foundation

/// Open, or done on a day. TSD BT 2.
enum TaskStatus: Hashable, Sendable {
    case open
    case done(on: CalendarDay)
}
