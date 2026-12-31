import Foundation

/// S-09 Bucket name sheet. TSD BT 7.
@MainActor
protocol BucketNameInteractor {
    /// Throws `BucketNameError`, `PersistenceError`.
    func createBucket(named name: String) async throws -> Bucket
    /// Throws `BucketNameError`, `TaskActionError.bucketNotFound`, `PersistenceError`.
    /// The same name (after trimming, same spelling) returns without a write.
    func renameBucket(_ bucketID: BucketID, to name: String) async throws -> Bucket
}
