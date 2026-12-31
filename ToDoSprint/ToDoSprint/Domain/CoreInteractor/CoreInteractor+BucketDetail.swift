import Foundation

extension CoreInteractor: BucketDetailInteractor {
    /// The bucket's open tasks ordered by `TaskOrderingPolicy.bucketOrder` (AC-25), re-emitted on every
    /// bucket or task change; nil when the bucket no longer exists. TSD BT 5.1.
    /// Iteration 1: every stored task is open and none is in Expired, so no status filter applies yet.
    func bucketDetailUpdates(for bucketID: BucketID) -> AsyncStream<BucketDetailSnapshot?> {
        let sources = Self.mergeLatest(bucketManager.bucketUpdates(), taskManager.taskUpdates())
        // `.some(nil)` emits "the bucket is gone"; see `compactMapDistinct`.
        return sources.compactMapDistinct { (buckets, tasks) -> BucketDetailSnapshot?? in
            guard let bucket = buckets.first(where: { $0.id == bucketID }) else { return .some(nil) }
            let ordered = TaskOrderingPolicy.bucketOrder(tasks.filter { $0.bucketID == bucketID })
            return BucketDetailSnapshot(
                bucket: bucket,
                tasks: ordered.map { PlacedTask(task: $0, bucketName: bucket.name) }
            )
        }
    }
}
