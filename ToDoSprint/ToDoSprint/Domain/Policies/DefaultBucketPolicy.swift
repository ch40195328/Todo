import Foundation

/// The bucket a new task starts in (AC-6, AC-12, AC-30, AC-41). Pure. TSD BT 6.4.
enum DefaultBucketPolicy {
    /// `.bucketDetail(id)` when it exists; else `lastUsedBucketID` when it exists; else the first bucket
    /// in creation order; else nil (ask for a bucket inline). `buckets` is in creation order.
    static func defaultBucketID(
        origin: TaskEditorOrigin,
        buckets: [Bucket],
        lastUsedBucketID: BucketID?
    ) -> BucketID? {
        let existing = Set(buckets.map(\.id))
        if case .bucketDetail(let id) = origin, existing.contains(id) {
            return id
        }
        if let lastUsedBucketID, existing.contains(lastUsedBucketID) {
            return lastUsedBucketID
        }
        return buckets.first?.id
    }
}
