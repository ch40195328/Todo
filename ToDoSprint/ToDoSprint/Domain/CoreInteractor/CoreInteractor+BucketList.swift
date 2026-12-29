import Foundation

extension CoreInteractor: BucketListInteractor {
    func bucketListUpdates() -> AsyncStream<BucketListSnapshot> {
        fatalError("Iteration 1 stub")
    }

    func deletionSummary(for bucketID: BucketID) async throws -> BucketDeletionSummary {
        fatalError("Iteration 1 stub")
    }

    func deleteBucket(_ bucketID: BucketID) async throws {
        fatalError("Iteration 1 stub")
    }
}
