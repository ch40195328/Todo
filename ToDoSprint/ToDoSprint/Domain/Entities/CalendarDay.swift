import Foundation

/// A civil calendar day (Gregorian, no time zone). TSD BT 2, SP 2.
struct CalendarDay: Hashable, Comparable, Sendable {
    let year: Int
    let month: Int
    let day: Int

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// Gregorian components in `calendar.timeZone`; the only `Date` entry point.
    init(date: Date, calendar: Calendar) {
        fatalError("Iteration 0 stub")
    }

    /// Pure civil-day arithmetic, no Calendar.
    func adding(days: Int) -> CalendarDay {
        fatalError("Iteration 0 stub")
    }

    /// Whole days from self to other; negative when other is earlier.
    func days(to other: CalendarDay) -> Int {
        fatalError("Iteration 0 stub")
    }

    static func < (lhs: CalendarDay, rhs: CalendarDay) -> Bool {
        fatalError("Iteration 0 stub")
    }
}
