import Foundation

extension CoreInteractor: BucketNameInteractor {
    func createBucket(named name: String) async throws -> Bucket {
        fatalError("Iteration 1 stub")
    }

    func renameBucket(_ bucketID: BucketID, to name: String) async throws -> Bucket {
        fatalError("Iteration 1 stub")
    }
}
