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
        fatalError("Iteration 3 stub")
    }

    /// `.days(1)` "Due yesterday"; `.days(n)` "Due n days ago"; `.notCounted` "Due " + short date.
    /// Never "Due today" or a negative number. `deadlineDay` is the saved deadline day.
    static func overdueText(_ overdue: OverdueAge, deadlineDay: CalendarDay, locale: Locale) -> String {
        fatalError("Iteration 3 stub")
    }

    /// The VoiceOver form: "Due 2 days ago", "Due yesterday", `.notCounted` "Due Monday 7 January".
    static func overdueSpokenText(_ overdue: OverdueAge, deadlineDay: CalendarDay, locale: Locale) -> String {
        fatalError("Iteration 3 stub")
    }
}
