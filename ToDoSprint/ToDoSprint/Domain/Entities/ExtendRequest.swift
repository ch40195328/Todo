import Foundation

/// The kind of a dated deadline (Someday has no date). EX TSD 2.
enum DatedDeadlineKind: Hashable, Sendable {
    case firm
    case soft
}

/// The date the user picked in S-11. EX TSD 2.
enum ExtendDate: Hashable, Sendable {
    /// today + 1 (EX AC-37).
    case plusOneDay
    /// today + 7.
    case plusOneWeek
    /// Today or later; a day before today is `ExtendError.dateInPast` (EX AC-10).
    case chosen(CalendarDay)
}

/// What the user asked for in S-11. Someday with a date cannot be expressed. EX TSD 2.
enum ExtendRequest: Hashable, Sendable {
    case dated(DatedDeadlineKind, ExtendDate)
    /// "Save as Someday" (EX AC-26).
    case someday
}

/// EX TSD 9.1.
enum ExtendError: Error, Equatable, Sendable {
    /// No longer in Expired.
    case notExpired
    /// The chosen day is before today (EX AC-10).
    case dateInPast
}
