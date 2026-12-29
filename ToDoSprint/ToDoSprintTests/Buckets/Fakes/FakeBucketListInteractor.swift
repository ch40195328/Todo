import Foundation
@testable import ToDoSprint

/// Fake S-07 feature protocol. The test pushes snapshots and decides how each call ends.
@MainActor
final class FakeBucketListInteractor: BucketListInteractor {
    enum Call: Equatable {
        case bucketListUpdates
        case deletionSummary(BucketID)
        case deleteBucket(BucketID)
    }

    private var continuations: [AsyncStream<BucketListSnapshot>.Continuation] = []
    private var current: BucketListSnapshot?

    private(set) var calls: [Call] = []
    /// Returned by `deletionSummary(for:)`; a missing id throws `TaskActionError.bucketNotFound`.
    var deletionSummaries: [BucketID: BucketDeletionSummary] = [:]
    var deletionSummaryError: PersistenceError?
    /// Thrown by `deleteBucket(_:)` while non-nil.
    var deleteBucketError: PersistenceError?

    init(snapshot: BucketListSnapshot?) {
        self.current = snapshot
    }

    var deleteBucketCalls: [BucketID] {
        calls.compactMap { call in
            if case .deleteBucket(let id) = call { return id }
            return nil
        }
    }

    func send(_ snapshot: BucketListSnapshot) {
        current = snapshot
        for continuation in continuations { continuation.yield(snapshot) }
    }

    func bucketListUpdates() -> AsyncStream<BucketListSnapshot> {
        calls.append(.bucketListUpdates)
        let (stream, continuation) = AsyncStream<BucketListSnapshot>.makeStream()
        continuations.append(continuation)
        if let current { continuation.yield(current) }
        return stream
    }

    func deletionSummary(for bucketID: BucketID) async throws -> BucketDeletionSummary {
        calls.append(.deletionSummary(bucketID))
        if let deletionSummaryError { throw deletionSummaryError }
        guard let summary = deletionSummaries[bucketID] else { throw TaskActionError.bucketNotFound }
        return summary
    }

    func deleteBucket(_ bucketID: BucketID) async throws {
        calls.append(.deleteBucket(bucketID))
        if let deleteBucketError { throw deleteBucketError }
    }
}
