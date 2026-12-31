import Foundation

extension CoreInteractor: BucketListInteractor {
    /// Buckets in creation order, each with its open task count, including tasks in a sprint
    /// (APP-FLOW S-07), on every bucket or task change. Done tasks are not counted (AC-28).
    func bucketListUpdates() -> AsyncStream<BucketListSnapshot> {
        Self.mergeLatest(bucketManager.bucketUpdates(), taskManager.taskUpdates()).compactMapDistinct { pair in
            let (buckets, tasks) = pair
            let openTasks = tasks.filter { $0.status == .open }
            let counts = Dictionary(grouping: openTasks, by: \.bucketID).mapValues(\.count)
            return BucketListSnapshot(buckets: buckets.map { bucket in
                BucketSummary(bucket: bucket, openTaskCount: counts[bucket.id] ?? 0)
            })
        }
    }

    /// O-4 counts at this moment (AC-4, AC-34): open tasks, and done tasks in the Done section of the
    /// active sprint. Throws `TaskActionError.bucketNotFound`, `PersistenceError`.
    func deletionSummary(for bucketID: BucketID) async throws -> BucketDeletionSummary {
        let bucket = try await existingBucket(bucketID)
        let tasks = try await taskManager.tasks(inBucket: bucketID)
        let currentSprint = try await sprintManager.schedule()?.currentSprint
        let doneInSprint = tasks.filter {
            SprintPlacementPolicy.placement(of: $0, currentSprint: currentSprint) == .doneInThisSprint
        }
        return BucketDeletionSummary(
            bucketName: bucket.name,
            openTaskCount: tasks.filter { $0.status == .open }.count,
            doneInSprintCount: doneInSprint.count
        )
    }

    /// BT TSD 5.3 "Delete bucket" (AC-4, AC-33, AC-34, AC-51): snapshot the bucket, every task record of
    /// it (any status, so Done-section entries go too) and whether it was the last used bucket; delete the
    /// bucket, then its tasks. If the task delete fails, the bucket is restored (compensation) and the
    /// error is rethrown, so the user sees "Nothing was changed." and no bar is ended (BT TSD 9.3).
    /// Then the undo toasts of its tasks end (`UndoInvalidationPolicy`), `recordDataChange()`, and the
    /// bucket's own undo toast shows. A bucket already gone is left alone.
    func deleteBucket(_ bucketID: BucketID) async throws {
        guard let bucket = try await bucketManager.buckets().first(where: { $0.id == bucketID }) else {
            return
        }
        let tasks = try await taskManager.tasks(inBucket: bucketID)
        let wasLastUsed = try await bucketManager.lastUsedBucketID() == bucketID
        try await bucketManager.delete(bucketID)
        do {
            try await taskManager.delete(tasks.map(\.id))
        } catch {
            // If the compensation fails too, the remaining tasks are bucket-less and listed nowhere;
            // no data is lost (BT TSD 9.3). The Manager logs the failed save.
            try? await bucketManager.restore(bucket)
            throw error
        }
        let ended = UndoInvalidationPolicy.barsEndedByBucketDeletion(
            bars: await transientBarManager.bars(),
            bucketID: bucketID,
            deletedTaskIDs: Set(tasks.map(\.id))
        )
        await endBars(ended)
        await recordDataChange()
        await showUndo(.deletedBucket(bucket, tasks: tasks, wasLastUsed: wasLastUsed))
    }

    private func existingBucket(_ bucketID: BucketID) async throws -> Bucket {
        guard let bucket = try await bucketManager.buckets().first(where: { $0.id == bucketID }) else {
            throw TaskActionError.bucketNotFound
        }
        return bucket
    }
}
