import Foundation

/// Tasks. TSD BT 4.2.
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
    /// SP TSD 4.4, 9.3: compare-and-replace for the day evaluation, so it never overwrites a user edit.
    /// Each replacement is written only when the stored task equals `expected`; the others are skipped
    /// (a missing task too). One save for the written ones; returns the skipped IDs.
    /// A failed save rolls back everything and throws `PersistenceError.saveFailed`.
    func replaceIfUnchanged(_ replacements: [TaskReplacement]) async throws -> Set<TaskID>
    /// One save.
    func delete(_ ids: [TaskID]) async throws
    /// One save; upsert with the same ids and createdAt; idempotent (undo, BT TSD 5.4).
    func restore(_ tasks: [Task]) async throws
}
