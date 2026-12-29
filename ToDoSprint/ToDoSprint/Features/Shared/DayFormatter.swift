import Foundation

/// Pure date formatting for display. TSD SP 8.
/// Fixed English names computed from `CalendarDay` itself, so no locale or time zone can change the output.
enum DayFormatter {
    /// "Sat 12 Jan".
    static func short(_ day: CalendarDay) -> String {
        "\(shortWeekdays[day.weekdayIndex]) \(day.day) \(shortMonths[monthIndex(day)])"
    }

    /// VoiceOver long form: "Saturday 12 January".
    static func long(_ day: CalendarDay) -> String {
        "\(longWeekdays[day.weekdayIndex]) \(day.day) \(longMonths[monthIndex(day)])"
    }

    private static func monthIndex(_ day: CalendarDay) -> Int {
        min(max(day.month - 1, 0), 11)
    }

    private static let shortWeekdays = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
    private static let longWeekdays = [
        "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday",
    ]
    private static let shortMonths = [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
    ]
    private static let longMonths = [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December",
    ]
}
