import Foundation

/// Pure date formatting for display. TSD SP 8; APP-FLOW: dates use the device locale's format.
/// Formats the civil day as Gregorian noon UTC, so no device time zone can shift the day.
enum DayFormatter {
    /// en_GB: "Sat 12 Jan". Follows `locale` (the device locale by default); tests pin en_GB.
    static func short(_ day: CalendarDay, locale: Locale = .autoupdatingCurrent) -> String {
        format(day, template: "EEE d MMM", locale: locale)
    }

    /// VoiceOver long form, en_GB: "Saturday 12 January".
    static func long(_ day: CalendarDay, locale: Locale = .autoupdatingCurrent) -> String {
        format(day, template: "EEEE d MMMM", locale: locale)
    }

    private static func format(_ day: CalendarDay, template: String, locale: Locale) -> String {
        let calendar = gregorianUTC
        let components = DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)
        guard let date = calendar.date(from: components) else { return "" }
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = locale
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: date)
    }

    private static var gregorianUTC: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? calendar.timeZone
        return calendar
    }
}
