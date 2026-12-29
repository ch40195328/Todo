import Foundation

/// What a new-task editor needs. TSD BT 2.
struct NewTaskContext: Hashable, Sendable {
    let today: CalendarDay
    /// Creation order, for the bucket chip menu.
    let buckets: [Bucket]
    /// Nil means "ask for a bucket inline" (AC-30).
    let defaultBucketID: BucketID?
}

/// What an edit-mode editor needs. TSD BT 2, iteration 1 subset (no expiry fields).
struct TaskEditorSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let placedTask: PlacedTask
    /// Creation order.
    let buckets: [Bucket]
}
