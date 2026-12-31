import Foundation

extension CoreInteractor: BucketDetailInteractor {
    /// The bucket's open tasks ordered by `TaskOrderingPolicy.bucketOrder` (AC-25) with today from
    /// `dayUpdates()` (SP TSD 5.3), re-emitted on every bucket, task or day change; nil when the bucket
    /// no longer exists. TSD BT 5.1.
    /// Iteration 1: every stored task is open and none is in Expired, so no status filter applies yet.
    func bucketDetailUpdates(for bucketID: BucketID) -> AsyncStream<BucketDetailSnapshot?> {
        let catalog = Self.mergeLatest(bucketManager.bucketUpdates(), taskManager.taskUpdates())
        let sources = Self.mergeLatest(catalog, dayManager.dayUpdates())
        // `.some(nil)` emits "the bucket is gone"; see `compactMapDistinct`.
        return sources.compactMapDistinct { (catalog, today) -> BucketDetailSnapshot?? in
            let (buckets, tasks) = catalog
            guard let bucket = buckets.first(where: { $0.id == bucketID }) else { return .some(nil) }
            let ordered = TaskOrderingPolicy.bucketOrder(tasks.filter { $0.bucketID == bucketID })
            return BucketDetailSnapshot(
                bucket: bucket,
                // Iteration 2 stub: placed with `SprintPlacementPolicy` by Track 1 (badge, AC-29, AC-37).
                tasks: ordered.map { PlacedTask(task: $0, placement: .none, bucketName: bucket.name) },
                today: today
            )
        }
    }
}
