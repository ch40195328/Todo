import Foundation
@testable import ToDoSprint

/// Fake S-09 feature protocol. Records each call with the name it received; the test decides the outcome.
@MainActor
final class FakeBucketNameInteractor: BucketNameInteractor {
    enum Call: Equatable {
        case createBucket(String)
        case renameBucket(BucketID, String)
    }

    private(set) var calls: [Call] = []
    /// Thrown by the next calls while non-nil (a `BucketNameError`, `PersistenceError` or `TaskActionError`).
    var error: (any Error)?
    /// The id given to a created bucket.
    var createdID = BucketID(rawValue: UUID())
    /// The createdAt of created and renamed buckets.
    var createdAt = Track1.utc(2030, 1, 3, 9, 0)
    /// When true, each call suspends until `release()`.
    var holdsCalls = false
    private var held: CheckedContinuation<Void, Never>?

    init() {}

    func release() {
        held?.resume()
        held = nil
    }

    func createBucket(named name: String) async throws -> Bucket {
        calls.append(.createBucket(name))
        await holdIfNeeded()
        if let error { throw error }
        return Bucket(id: createdID, name: name, createdAt: createdAt)
    }

    func renameBucket(_ bucketID: BucketID, to name: String) async throws -> Bucket {
        calls.append(.renameBucket(bucketID, name))
        await holdIfNeeded()
        if let error { throw error }
        return Bucket(id: bucketID, name: name, createdAt: createdAt)
    }

    private func holdIfNeeded() async {
        guard holdsCalls else { return }
        await withCheckedContinuation { continuation in
            held = continuation
        }
    }
}
