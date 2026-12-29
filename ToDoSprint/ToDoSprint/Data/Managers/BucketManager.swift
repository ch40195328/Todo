import Foundation

/// Buckets and the bucket catalog state (Inbox seed, last used bucket). TSD BT 4.2, iteration 1 subset.
/// Each write saves once; a failed save rolls back and throws `PersistenceError.saveFailed`;
/// a store that cannot open throws `PersistenceError.loadFailed`. Calls no other Manager.
protocol BucketManager: Sendable {
    /// Creation order.
    func buckets() async throws -> [Bucket]
    /// The current value, then after every write; equal consecutive values dropped.
    func bucketUpdates() -> AsyncStream<[Bucket]>
    func insert(_ bucket: Bucket) async throws
    func rename(_ id: BucketID, to name: String) async throws
    func delete(_ id: BucketID) async throws
    /// Upsert with the same id and createdAt; idempotent. Iteration 1: compensation when deleting
    /// a bucket's tasks fails (TSD BT 5.3 "Delete bucket" step 3).
    func restore(_ bucket: Bucket) async throws
    /// Inserts `inbox` and sets `inboxSeeded` in one save; false when it was seeded before.
    func seedInboxIfNeeded(_ inbox: Bucket) async throws -> Bool
    func lastUsedBucketID() async throws -> BucketID?
    func setLastUsedBucketID(_ id: BucketID) async throws
}
