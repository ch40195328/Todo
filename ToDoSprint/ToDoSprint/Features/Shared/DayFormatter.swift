import Foundation
import Synchronization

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

    /// One formatter per template and locale, created once and reused (formatters are costly to build).
    private static let formatters = Mutex<[String: DateFormatter]>([:])

    private static func format(_ day: CalendarDay, template: String, locale: Locale) -> String {
        let components = DateComponents(year: day.year, month: day.month, day: day.day, hour: 12)
        guard let date = gregorianUTC.date(from: components) else {
            // Never an empty string: a day the calendar cannot build is shown in ISO order.
            return fallback(day)
        }
        let key = "\(template)|\(locale.identifier)"
        return formatters.withLock { cache in
            let formatter = cache[key] ?? makeFormatter(template: template, locale: locale)
            cache[key] = formatter
            return formatter.string(from: date)
        }
    }

    /// The locale is set before the calendar, so the calendar keeps the Gregorian identifier and
    /// UTC; the template is applied last, once both are in place.
    private static func makeFormatter(template: String, locale: Locale) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = gregorianUTC
        formatter.timeZone = gregorianUTC.timeZone
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter
    }

    private static func fallback(_ day: CalendarDay) -> String {
        let month = day.month < 10 ? "0\(day.month)" : "\(day.month)"
        let dayOfMonth = day.day < 10 ? "0\(day.day)" : "\(day.day)"
        return "\(day.year)-\(month)-\(dayOfMonth)"
    }

    private static let gregorianUTC: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? calendar.timeZone
        return calendar
    }()
}
