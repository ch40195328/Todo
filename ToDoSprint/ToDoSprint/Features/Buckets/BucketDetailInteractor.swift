import Foundation

/// S-08 Bucket detail. TSD BT 7, iteration 1 subset (no row actions, no bucket rename or delete here).
@MainActor
protocol BucketDetailInteractor {
    /// The current snapshot, then on every change; nil when the bucket no longer exists.
    func bucketDetailUpdates(for bucketID: BucketID) -> AsyncStream<BucketDetailSnapshot?>
}
