import Foundation

/// What a new-task editor needs. TSD BT 2.
struct NewTaskContext: Hashable, Sendable {
    let today: CalendarDay
    /// Creation order, for the bucket chip menu.
    let buckets: [Bucket]
    /// Nil means "ask for a bucket inline" (AC-30).
    let defaultBucketID: BucketID?
}

/// What an edit-mode (and expired-variant) editor needs. TSD BT 2.
struct TaskEditorSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let placedTask: PlacedTask
    /// `ExpiryPolicy.isInExpired` (EX TSD 6.3).
    let isExpired: Bool
    /// Non-nil exactly when `isExpired` (EX TSD 5.8).
    let overdue: OverdueAge?
    /// Creation order.
    let buckets: [Bucket]

    /// `isExpired` and `overdue` default to "not expired", so the iteration 1 and 2 call sites compile.
    init(
        today: CalendarDay,
        placedTask: PlacedTask,
        isExpired: Bool = false,
        overdue: OverdueAge? = nil,
        buckets: [Bucket]
    ) {
        self.today = today
        self.placedTask = placedTask
        self.isExpired = isExpired
        self.overdue = overdue
        self.buckets = buckets
    }
}
