import Foundation

/// TSD BT 2, iteration 1 subset (no Expired count, no sprint placement).
struct BucketSummary: Hashable, Sendable {
    let bucket: Bucket
    /// Open tasks of the bucket (APP-FLOW S-07).
    let openTaskCount: Int
}

struct BucketListSnapshot: Hashable, Sendable {
    /// Creation order.
    let buckets: [BucketSummary]
}

/// A task with its bucket's name joined at read time. Iteration 1: no `placement` yet.
struct PlacedTask: Hashable, Sendable {
    let task: Task
    let bucketName: String
}

struct BucketDetailSnapshot: Hashable, Sendable {
    let bucket: Bucket
    /// Open tasks, ordered by `TaskOrderingPolicy.bucketOrder`.
    let tasks: [PlacedTask]
    /// From `DayManager.dayUpdates()`; the rows are worded against it (SP TSD 5.3).
    let today: CalendarDay
}

/// O-4 counts. Iteration 1: no expired or Done-section counts yet.
struct BucketDeletionSummary: Hashable, Sendable {
    let bucketName: String
    let openTaskCount: Int

    var deletedTaskCount: Int { openTaskCount }
}
