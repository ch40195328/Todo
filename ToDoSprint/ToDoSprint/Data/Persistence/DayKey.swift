import Foundation

/// The yyyymmdd day-key rule (TSD BT 3): `CalendarDay` <-> `Int`. Used only by Managers.
enum DayKey {
    static func key(for day: CalendarDay) -> Int {
        day.year * 10_000 + day.month * 100 + day.day
    }

    /// Nil for a key that is not a real Gregorian day (it is then dropped and logged by the caller).
    static func day(from key: Int?) -> CalendarDay? {
        guard let key, key > 0 else { return nil }
        let candidate = CalendarDay(year: key / 10_000, month: (key / 100) % 100, day: key % 100)
        guard (1...12).contains(candidate.month), (1...31).contains(candidate.day) else { return nil }
        // A round trip through day numbers rejects days such as 31 February.
        guard CalendarDay(dayNumber: candidate.dayNumber) == candidate else { return nil }
        return candidate
    }
}
