import Foundation

/// Where a task row is shown. TSD BT 8.0, iteration 1 subset.
enum TaskRowContext: Hashable, Sendable {
    case myBuckets
}

/// One task row, identical in every list (AC-26). TSD BT 8.0, iteration 1 subset (no badge,
/// carried marker or row actions).
struct TaskRowDisplay: Identifiable, Hashable, Sendable {
    let id: TaskID
    /// Never truncated by the View.
    let title: String
    /// "2h", "10h+".
    let effortText: String
    /// "Thu 10 Jan"; nil for Someday.
    let deadlineText: String?
    /// "Firm" or nil (AC-26).
    let firmLabel: String?
    /// The BT UX 2 meta line: "2h · Firm · Due Thu 10 Jan", "1h · Someday".
    let metaText: String
    /// "Call bank. 2 hours, Firm, due Thursday 10 January."
    let accessibilityLabel: String
}

/// Pure mapper from a placed task to its row. TSD BT 8.0.
enum TaskRowDisplayMapper {
    static func display(
        for placedTask: PlacedTask,
        today: CalendarDay,
        context: TaskRowContext,
        locale: Locale
    ) -> TaskRowDisplay {
        fatalError("Iteration 1 stub")
    }
}
