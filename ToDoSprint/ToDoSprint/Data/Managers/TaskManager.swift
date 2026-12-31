import Foundation

/// Tasks. TSD BT 4.2, iteration 1 subset (no batch update, compare-and-replace or restore yet).
/// Each write saves once; a failed save rolls back and throws `PersistenceError.saveFailed`;
/// a store that cannot open throws `PersistenceError.loadFailed`. Calls no other Manager.
protocol TaskManager: Sendable {
    func tasks() async throws -> [Task]
    /// The current value, then after every write; equal consecutive values dropped.
    func taskUpdates() -> AsyncStream<[Task]>
    func task(_ id: TaskID) async throws -> Task?
    /// Every record of the bucket.
    func tasks(inBucket id: BucketID) async throws -> [Task]
    func insert(_ task: Task) async throws
    func update(_ task: Task) async throws
    /// One save. Iteration 1: used by bucket deletion (AC-4) only.
    func delete(_ ids: [TaskID]) async throws
}
