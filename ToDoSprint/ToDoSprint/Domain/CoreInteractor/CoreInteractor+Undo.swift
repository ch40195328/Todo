import Foundation

/// The restore of each undo payload (BT TSD 5.4 step 3, 5.4.2). Helpers for `undo(_:)`. Track 1.
extension CoreInteractor {
    /// `.deletedTask(t)`: `taskManager.restore([t])`. `.completedOutsideSprint(before)`: `update(before)`.
    /// `.deletedBucket(b, tasks, wasLastUsed)`: `bucketManager.restore(b)` -> `taskManager.restore(tasks)`
    /// (on failure delete the bucket again and rethrow) -> `setLastUsedBucketID` when `wasLastUsed`
    /// (failure logged). The restored tasks keep their membership and status (AC-33, AC-34).
    /// Throws `PersistenceError`.
    func restore(_ payload: UndoPayload) async throws {
        fatalError("Iteration 2 stub")
    }
}
