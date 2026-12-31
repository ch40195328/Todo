import Foundation

/// One S-10 row. TSD EX 8.1. No colour, tint or emphasis field (EX AC-5, AC-22): the View uses the
/// secondary label colour and a neutral Delete tint.
struct ExpiredTaskRowDisplay: Identifiable, Hashable, Sendable {
    let id: TaskID
    /// The saved (trimmed) title, never truncated.
    let title: String
    /// "Due yesterday" | "Due 3 days ago" | `.notCounted`: "Due Mon 7 Jan" (EX AC-51).
    let overdueText: String
    /// "2h · Firm · Mon 7 Jan · from Work".
    let metaText: String
    /// "Submit expenses. Due 2 days ago. 2 hours, Firm, deadline Monday 7 January, from Work."
    let accessibilityLabel: String
    /// "Mark done, Submit expenses".
    let markDoneLabel: String
    /// "Extend deadline, Submit expenses".
    let extendLabel: String
    /// "Delete, Submit expenses".
    let deleteLabel: String
}

/// `ExpiredTaskItem` + today -> `ExpiredTaskRowDisplay`. Effort, type and date come from
/// `TaskRowDisplayMapper` with `.expired`. Pure. TSD EX 8.1. Track B.
enum ExpiredTaskRowDisplayMapper {
    static func display(for item: ExpiredTaskItem, today: CalendarDay, locale: Locale) -> ExpiredTaskRowDisplay {
        let placed = PlacedTask(task: item.task, placement: .none, bucketName: item.bucketName)
        let row = TaskRowDisplayMapper.display(for: placed, today: today, context: .expired, locale: locale)
        let deadlineDay = item.task.deadline.day ?? item.task.expiredOn ?? today
        let spoken = overdueSpokenText(item.overdue, deadlineDay: deadlineDay, locale: locale)
        let titlePrefix = "\(row.title). "
        let details = row.accessibilityLabel.hasPrefix(titlePrefix)
            ? String(row.accessibilityLabel.dropFirst(titlePrefix.count))
            : row.accessibilityLabel
        return ExpiredTaskRowDisplay(
            id: row.id,
            title: row.title,
            overdueText: overdueText(item.overdue, deadlineDay: deadlineDay, locale: locale),
            metaText: row.metaText,
            accessibilityLabel: "\(titlePrefix)\(spoken). \(details)",
            markDoneLabel: "Mark done, \(row.title)",
            extendLabel: "Extend deadline, \(row.title)",
            deleteLabel: "Delete, \(row.title)"
        )
    }

    /// `.days(1)` "Due yesterday"; `.days(n)` "Due n days ago"; `.notCounted` "Due " + short date.
    /// Never "Due today" or a negative number. `deadlineDay` is the saved deadline day.
    static func overdueText(_ overdue: OverdueAge, deadlineDay: CalendarDay, locale: Locale) -> String {
        "Due \(phrase(overdue, date: DayFormatter.short(deadlineDay, locale: locale)))"
    }

    /// The VoiceOver form: "Due 2 days ago", "Due yesterday", `.notCounted` "Due Monday 7 January".
    static func overdueSpokenText(_ overdue: OverdueAge, deadlineDay: CalendarDay, locale: Locale) -> String {
        "Due \(phrase(overdue, date: DayFormatter.long(deadlineDay, locale: locale)))"
    }

    /// "yesterday", "3 days ago", or the date; whole days only. A count below 1 never reaches `.days`
    /// (`ExpiryPolicy.overdueAge`); if it does, the date is shown.
    static func phrase(_ overdue: OverdueAge, date: String) -> String {
        switch overdue {
        case .days(let count) where count == 1: "yesterday"
        case .days(let count) where count > 1: "\(count) days ago"
        case .days, .notCounted: date
        }
    }
}
