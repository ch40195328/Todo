import Foundation

/// Tasks. TSD BT 4.2, iteration 2 subset (no compare-and-replace yet; it comes with rollover).
/// Each write saves once; a failed save rolls back and throws `PersistenceError.saveFailed`;
/// a store that cannot open throws `PersistenceError.loadFailed`. Calls no other Manager.
protocol TaskManager: Sendable {
    func tasks() async throws -> [Task]
    /// The current value, then after every write; equal consecutive values dropped.
    func taskUpdates() -> AsyncStream<[Task]>
    func task(_ id: TaskID) async throws -> Task?
    /// Every record of the bucket, any status.
    func tasks(inBucket id: BucketID) async throws -> [Task]
    func insert(_ task: Task) async throws
    func update(_ task: Task) async throws
    /// SP TSD 4.4: one save, all or none (the picker's "Add n tasks").
    func update(_ tasks: [Task]) async throws
    /// One save.
    func delete(_ ids: [TaskID]) async throws
    /// One save; upsert with the same ids and createdAt; idempotent (undo, BT TSD 5.4).
    func restore(_ tasks: [Task]) async throws
}
