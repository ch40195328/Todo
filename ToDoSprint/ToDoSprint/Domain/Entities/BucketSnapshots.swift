import Foundation

/// TSD BT 2, iteration 2 subset (no Expired count).
struct BucketSummary: Hashable, Sendable {
    let bucket: Bucket
    /// Open tasks of the bucket, including tasks in a sprint (APP-FLOW S-07).
    let openTaskCount: Int
}

struct BucketListSnapshot: Hashable, Sendable {
    /// Creation order.
    let buckets: [BucketSummary]
}

/// A task with its sprint placement and its bucket's name joined at read time. TSD BT 2.
struct PlacedTask: Hashable, Sendable {
    let task: Task
    /// From `SprintPlacementPolicy` against the current sprint.
    let placement: SprintPlacement
    let bucketName: String
}

struct BucketDetailSnapshot: Hashable, Sendable {
    let bucket: Bucket
    /// Open tasks, ordered by `TaskOrderingPolicy.bucketOrder`.
    let tasks: [PlacedTask]
    /// From `DayManager.dayUpdates()`; the rows are worded against it (SP TSD 5.3).
    let today: CalendarDay
}

/// O-4 counts. Iteration 2: no expired count yet.
struct BucketDeletionSummary: Hashable, Sendable {
    let bucketName: String
    /// Open tasks.
    let openTaskCount: Int
    /// Done-section entries that will leave (BT AC-34).
    let doneInSprintCount: Int

    var deletedTaskCount: Int { openTaskCount }
}
