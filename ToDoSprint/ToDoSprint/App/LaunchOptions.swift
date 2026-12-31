import Foundation

/// Reads the UI-testing launch arguments. `-ui-testing` gives an in-memory store;
/// `-ui-testing-today yyyy-MM-dd` (only together with `-ui-testing`) freezes the clock at noon of that day.
struct LaunchOptions: Equatable {
    static let uiTestingFlag = "-ui-testing"
    static let todayFlag = "-ui-testing-today"

    let inMemory: Bool
    /// Year, month and day from `-ui-testing-today`, or `nil` when absent, malformed or not UI testing.
    let fixedToday: DateComponents?

    init(arguments: [String]) {
        inMemory = arguments.contains(Self.uiTestingFlag)
        guard inMemory,
              let index = arguments.firstIndex(of: Self.todayFlag),
              arguments.indices.contains(index + 1)
        else {
            fixedToday = nil
            return
        }
        fixedToday = Self.parseDay(arguments[index + 1])
    }

    /// Strict `yyyy-MM-dd` with ASCII digits; the calendar check happens in `FixedClockService`.
    static func parseDay(_ text: String) -> DateComponents? {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }),
              let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2])
        else { return nil }
        return DateComponents(year: year, month: month, day: day)
    }

    /// The fixed clock when `-ui-testing-today` names a real day, otherwise the system clock.
    func makeClock(timeZone: TimeZone = .current) -> any ClockService {
        if let day = fixedToday, let year = day.year, let month = day.month, let dayOfMonth = day.day,
           let fixed = FixedClockService(year: year, month: month, day: dayOfMonth, timeZone: timeZone) {
            return fixed
        }
        return SystemClockService()
    }
}
