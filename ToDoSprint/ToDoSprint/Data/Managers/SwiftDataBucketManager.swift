import Foundation

/// Each call uses its own `ModelContext` from `persistence.container()` (as `SwiftDataSprintManager`).
actor SwiftDataBucketManager: BucketManager {
    private let persistence: any PersistenceService

    init(persistence: any PersistenceService) {
        self.persistence = persistence
    }

    func buckets() async throws -> [Bucket] {
        fatalError("Iteration 1 stub")
    }

    nonisolated func bucketUpdates() -> AsyncStream<[Bucket]> {
        fatalError("Iteration 1 stub")
    }

    func insert(_ bucket: Bucket) async throws {
        fatalError("Iteration 1 stub")
    }

    func rename(_ id: BucketID, to name: String) async throws {
        fatalError("Iteration 1 stub")
    }

    func delete(_ id: BucketID) async throws {
        fatalError("Iteration 1 stub")
    }

    func restore(_ bucket: Bucket) async throws {
        fatalError("Iteration 1 stub")
    }

    func seedInboxIfNeeded(_ inbox: Bucket) async throws -> Bool {
        fatalError("Iteration 1 stub")
    }

    func lastUsedBucketID() async throws -> BucketID? {
        fatalError("Iteration 1 stub")
    }

    func setLastUsedBucketID(_ id: BucketID) async throws {
        fatalError("Iteration 1 stub")
    }
}
