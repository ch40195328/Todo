import Foundation

/// The S-12 read-only rows (DX-1: plain labelled rows, static text, no button trait). TSD EX 8.3.
struct ExpiredDetailsDisplay: Hashable, Sendable {
    /// "Deadline".
    let deadlineRowTitle: String
    /// "Firm · Mon 7 Jan".
    let deadlineText: String
    /// The rules of EX TSD 8.1: "Due 2 days ago", "Due yesterday", "Due Mon 7 Jan".
    let overdueText: String
    /// "Bucket".
    let bucketRowTitle: String
    /// "Work".
    let bucketText: String
    /// "Deadline, Firm, Monday 7 January, due 2 days ago".
    let deadlineAccessibilityLabel: String
    /// "Bucket, Work".
    let bucketAccessibilityLabel: String
}

/// Saved task + overdue age -> `ExpiredDetailsDisplay`. Pure. Track B.
enum ExpiredDetailsDisplayMapper {
    static func display(for placedTask: PlacedTask, overdue: OverdueAge, locale: Locale) -> ExpiredDetailsDisplay {
        fatalError("Iteration 3 stub")
    }
}
