import Foundation

/// A clock frozen at noon of one day, for UI tests only (launch argument `-ui-testing-today`).
/// No logic beyond answering the fixed time. `sleep(for:)` never wakes on its own: it suspends
/// until the calling task is cancelled, so midnight timers never fire under a fixed clock.
final class FixedClockService: ClockService {
    let calendar: Calendar
    private let fixedNow: Date

    /// The date is read as Gregorian; `calendar` is the current calendar in `timeZone`.
    /// `nil` when the day does not exist in `timeZone` (for example 2025-02-30).
    init?(year: Int, month: Int, day: Int, timeZone: TimeZone = .current) {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = timeZone
        let components = DateComponents(year: year, month: month, day: day, hour: 12)
        guard let date = gregorian.date(from: components),
              gregorian.dateComponents([.year, .month, .day], from: date) == DateComponents(year: year, month: month, day: day)
        else { return nil }
        var calendar = Calendar.current
        calendar.timeZone = timeZone
        self.calendar = calendar
        self.fixedNow = date
    }

    func now() -> Date {
        fixedNow
    }

    func sleep(for duration: Duration) async throws {
        while true {
            try await _Concurrency.Task.sleep(for: .seconds(86_400))
        }
    }
}
