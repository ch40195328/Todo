import Foundation

/// S-08 Bucket detail. TSD BT 7, iteration 2 subset (no bucket rename or delete here: the More menu
/// is not in this iteration).
@MainActor
protocol BucketDetailInteractor {
    /// The current snapshot, then on every change; nil when the bucket no longer exists.
    func bucketDetailUpdates(for bucketID: BucketID) -> AsyncStream<BucketDetailSnapshot?>
    /// BT `+TaskCommands`. Throws `TaskActionError`, `PersistenceError`.
    func markDone(_ taskID: TaskID) async throws
    /// BT `+TaskCommands`. Throws `TaskActionError`, `PersistenceError`.
    func deleteTask(_ taskID: TaskID) async throws
    /// SP `+SprintCommands` (O-3, AC-38). Throws `TaskActionError`, `PersistenceError`.
    func addToSprint(_ taskID: TaskID, slot: SprintSlot) async throws
}
