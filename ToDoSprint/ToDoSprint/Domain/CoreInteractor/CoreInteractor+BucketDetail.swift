import Foundation

/// S-08 Bucket detail stream (BT TSD 5.1). `markDone` and `deleteTask` are the shared `+TaskCommands`
/// methods (Track 1); `addToSprint(_:slot:)` is the shared `+SprintCommands` method. Track 2.
extension CoreInteractor: BucketDetailInteractor {
    /// The bucket's open tasks ordered by `TaskOrderingPolicy.bucketOrder` (AC-25), each placed with
    /// `SprintPlacementPolicy` against the current sprint (badge, AC-29, AC-37), with today from
    /// `dayUpdates()` (SP TSD 5.3); re-emitted on every bucket, task, schedule or day change; nil when the
    /// bucket no longer exists. Done tasks leave the bucket view (BT AC-28, SP AC-24); tasks in Expired
    /// are not listed in their bucket (EX AC-31).
    func bucketDetailUpdates(for bucketID: BucketID) -> AsyncStream<BucketDetailSnapshot?> {
        let catalog = Self.mergeLatest(bucketManager.bucketUpdates(), taskManager.taskUpdates())
        let calendar = Self.mergeLatest(sprintManager.scheduleUpdates(), dayManager.dayUpdates())
        // `.some(nil)` emits "the bucket is gone"; see `compactMapDistinct`.
        return Self.mergeLatest(catalog, calendar).compactMapDistinct { (catalog, calendar) -> BucketDetailSnapshot?? in
            let (buckets, tasks) = catalog
            let (schedule, today) = calendar
            guard let bucket = buckets.first(where: { $0.id == bucketID }) else { return .some(nil) }
            let open = tasks.filter {
                $0.bucketID == bucketID && $0.status == .open && !ExpiryPolicy.isInExpired($0)
            }
            let sprint = schedule?.currentSprint
            return BucketDetailSnapshot(
                bucket: bucket,
                tasks: TaskOrderingPolicy.bucketOrder(open).map { task in
                    PlacedTask(
                        task: task,
                        placement: SprintPlacementPolicy.placement(of: task, currentSprint: sprint),
                        bucketName: bucket.name
                    )
                },
                today: today
            )
        }
    }
}
