import Foundation

/// S-07 My Buckets. TSD BT 7, iteration 1 subset (no Expired row, no undo).
@MainActor
protocol BucketListInteractor {
    /// The current snapshot, then on every bucket or task change; equal consecutive values dropped.
    func bucketListUpdates() -> AsyncStream<BucketListSnapshot>
    /// O-4 counts at this moment. Throws `TaskActionError.bucketNotFound`, `PersistenceError`.
    func deletionSummary(for bucketID: BucketID) async throws -> BucketDeletionSummary
    /// Deletes the bucket and all its tasks (AC-4). Throws `PersistenceError`.
    func deleteBucket(_ bucketID: BucketID) async throws
}
