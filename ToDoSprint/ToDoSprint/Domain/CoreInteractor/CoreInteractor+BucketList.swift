import Foundation

extension CoreInteractor: BucketListInteractor {
    /// Buckets in creation order, each with its task count (APP-FLOW S-07), on every bucket or task change.
    /// Iteration 1: tasks have no status or expiry yet, so every task of a bucket counts as open.
    func bucketListUpdates() -> AsyncStream<BucketListSnapshot> {
        Self.mergeLatest(bucketManager.bucketUpdates(), taskManager.taskUpdates()).compactMapDistinct { pair in
            let (buckets, tasks) = pair
            let counts = Dictionary(grouping: tasks, by: \.bucketID).mapValues(\.count)
            return BucketListSnapshot(buckets: buckets.map { bucket in
                BucketSummary(bucket: bucket, openTaskCount: counts[bucket.id] ?? 0)
            })
        }
    }

    /// O-4 counts at this moment (AC-4). Throws `TaskActionError.bucketNotFound`, `PersistenceError`.
    func deletionSummary(for bucketID: BucketID) async throws -> BucketDeletionSummary {
        guard let bucket = try await bucketManager.buckets().first(where: { $0.id == bucketID }) else {
            throw TaskActionError.bucketNotFound
        }
        let tasks = try await taskManager.tasks(inBucket: bucketID)
        // Iteration 2 stub: open and Done-section counts by status and placement (BT AC-34) come with Track 1.
        return BucketDeletionSummary(bucketName: bucket.name, openTaskCount: tasks.count, doneInSprintCount: 0)
    }

    /// Deletes the bucket, then every task record of it (AC-4; BT TSD 5.3 "Delete bucket").
    /// If the task delete fails, the bucket is restored (compensation) and the error is rethrown,
    /// so the user sees "Nothing was changed." (BT TSD 9.3). A bucket already gone is left alone.
    func deleteBucket(_ bucketID: BucketID) async throws {
        guard let bucket = try await bucketManager.buckets().first(where: { $0.id == bucketID }) else {
            return
        }
        let taskIDs = try await taskManager.tasks(inBucket: bucketID).map(\.id)
        try await bucketManager.delete(bucketID)
        do {
            try await taskManager.delete(taskIDs)
        } catch {
            // If the compensation fails too, the remaining tasks are bucket-less and listed nowhere;
            // no data is lost (BT TSD 9.3). The Manager logs the failed save.
            try? await bucketManager.restore(bucket)
            throw error
        }
    }
}
