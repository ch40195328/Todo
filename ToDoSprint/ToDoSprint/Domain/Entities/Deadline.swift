import Foundation

enum DeadlineKind: Hashable, Sendable {
    case firm
    case soft
    case someday
}

/// Date-only, local time zone (BT 3.2). TSD BT 2.
enum Deadline: Hashable, Sendable {
    case someday
    case firm(CalendarDay)
    case soft(CalendarDay)

    var kind: DeadlineKind {
        switch self {
        case .someday: .someday
        case .firm: .firm
        case .soft: .soft
        }
    }

    /// Nil for `.someday`.
    var day: CalendarDay? {
        switch self {
        case .someday: nil
        case .firm(let day), .soft(let day): day
        }
    }
}
