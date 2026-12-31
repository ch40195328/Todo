import Foundation

extension CoreInteractor: BucketNameInteractor {
    /// Validates with `BucketNamePolicy` and inserts the bucket at the end of creation order
    /// (AC-1, AC-2, AC-21 to AC-23). Throws `BucketNameError`, `PersistenceError`.
    func createBucket(named name: String) async throws -> Bucket {
        let existing = try await bucketManager.buckets()
        let normalized = try BucketNamePolicy.validate(name, existing: existing, excluding: nil).get()
        let bucket = Bucket(id: BucketID(rawValue: UUID()), name: normalized, createdAt: dayManager.now())
        try await bucketManager.insert(bucket)
        await recordDataChange()
        await endUndoBarsForReusedName(normalized)
        return bucket
    }

    /// Validates with the bucket itself excluded, so a case-only rename is accepted (AC-3, AC-50).
    /// The same name (after trimming, same spelling) returns the bucket without a write.
    /// Throws `BucketNameError`, `TaskActionError.bucketNotFound`, `PersistenceError`.
    func renameBucket(_ bucketID: BucketID, to name: String) async throws -> Bucket {
        let existing = try await bucketManager.buckets()
        guard var bucket = existing.first(where: { $0.id == bucketID }) else {
            throw TaskActionError.bucketNotFound
        }
        let normalized = try BucketNamePolicy.validate(name, existing: existing, excluding: bucketID).get()
        guard normalized != bucket.name else { return bucket }
        try await bucketManager.rename(bucketID, to: normalized)
        bucket.name = normalized
        await recordDataChange()
        await endUndoBarsForReusedName(normalized)
        return bucket
    }

    /// A name taken while a deleted bucket of that name can still be undone ends that undo, so undo can
    /// never create two buckets with one name (DECISIONS 2026-12-28, BT TSD 5.5).
    private func endUndoBarsForReusedName(_ name: String) async {
        let bars = await transientBarManager.bars()
        await endBars(UndoInvalidationPolicy.barsEndedByBucketName(bars: bars, name: name))
    }
}
