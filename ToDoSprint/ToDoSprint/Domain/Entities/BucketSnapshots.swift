import Foundation

/// TSD BT 2.
struct BucketSummary: Hashable, Sendable {
    let bucket: Bucket
    /// Open tasks of the bucket, including tasks in a sprint (APP-FLOW S-07).
    let openTaskCount: Int
}

struct BucketListSnapshot: Hashable, Sendable {
    /// EX TSD `expiredItems(...).count`; 0 hides the S-07 Expired row (EX AC-16, AC-24).
    let expiredTaskCount: Int
    /// Creation order.
    let buckets: [BucketSummary]

    /// `expiredTaskCount` defaults to 0, so the iteration 1 and 2 call sites compile.
    init(expiredTaskCount: Int = 0, buckets: [BucketSummary]) {
        self.expiredTaskCount = expiredTaskCount
        self.buckets = buckets
    }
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

/// O-4 counts. TSD BT 2.
struct BucketDeletionSummary: Hashable, Sendable {
    let bucketName: String
    /// Open tasks, not in Expired.
    let openTaskCount: Int
    /// Tasks of the bucket in Expired (EX AC-32).
    let expiredTaskCount: Int
    /// Done-section entries that will leave (BT AC-34).
    let doneInSprintCount: Int

    var deletedTaskCount: Int { openTaskCount + expiredTaskCount }

    /// `expiredTaskCount` defaults to 0, so the iteration 1 and 2 call sites compile.
    init(bucketName: String, openTaskCount: Int, expiredTaskCount: Int = 0, doneInSprintCount: Int) {
        self.bucketName = bucketName
        self.openTaskCount = openTaskCount
        self.expiredTaskCount = expiredTaskCount
        self.doneInSprintCount = doneInSprintCount
    }
}
