import Foundation
@testable import ToDoSprint

/// Fake S-08 feature protocol (iteration 1 subset). The test pushes snapshots; `nil` means the bucket is gone.
@MainActor
final class FakeBucketDetailInteractor: BucketDetailInteractor {
    private var continuations: [AsyncStream<BucketDetailSnapshot?>.Continuation] = []
    private var current: BucketDetailSnapshot??

    private(set) var requestedBucketIDs: [BucketID] = []

    /// `initial` is emitted on subscription (a `nil` snapshot included); pass `.none` to emit nothing yet.
    init(initial: BucketDetailSnapshot??) {
        self.current = initial
    }

    func send(_ snapshot: BucketDetailSnapshot?) {
        current = .some(snapshot)
        for continuation in continuations { continuation.yield(snapshot) }
    }

    func bucketDetailUpdates(for bucketID: BucketID) -> AsyncStream<BucketDetailSnapshot?> {
        requestedBucketIDs.append(bucketID)
        let (stream, continuation) = AsyncStream<BucketDetailSnapshot?>.makeStream()
        continuations.append(continuation)
        if case .some(let snapshot) = current { continuation.yield(snapshot) }
        return stream
    }

    // Iteration 2 stub compile fix: the row commands do nothing.
    func markDone(_ taskID: TaskID) async throws {}
    func deleteTask(_ taskID: TaskID) async throws {}
    func addToSprint(_ taskID: TaskID, slot: SprintSlot) async throws {}
}
