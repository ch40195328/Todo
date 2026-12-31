import Foundation

/// The restore of each undo payload (BT TSD 5.4 step 3, 5.4.2). Helpers for `undo(_:)`. Track 1.
extension CoreInteractor {
    /// `.deletedTask(t)`: `taskManager.restore([t])`. `.completedOutsideSprint(before)`: `update(before)`.
    /// `.deletedBucket(b, tasks, wasLastUsed)`: `bucketManager.restore(b)` -> `taskManager.restore(tasks)`
    /// (on failure delete the bucket again and rethrow) -> `setLastUsedBucketID` when `wasLastUsed`
    /// (failure logged). The restored tasks keep their membership and status (AC-33, AC-34).
    /// A restore is the snapshot as it was: no offer, no new toast (5.4.2).
    /// Throws `PersistenceError`; `TaskActionError.taskNotFound` when the completed task is gone.
    func restore(_ payload: UndoPayload) async throws {
        switch payload {
        case .deletedTask(let task):
            try await taskManager.restore([task])
        case .completedOutsideSprint(let before):
            try await taskManager.update(before)
        case .deletedBucket(let bucket, let tasks, let wasLastUsed):
            try await restoreBucket(bucket, tasks: tasks, wasLastUsed: wasLastUsed)
        case .acceptedSuggestion(let taskID, _, let plannedSprintStart, _):
            try await undoAcceptedSuggestion(taskID: taskID, plannedSprintStart: plannedSprintStart)
        case .skippedSuggestion(let taskID, _, let plannedSprintStart):
            try await undoSkippedSuggestion(taskID: taskID, plannedSprintStart: plannedSprintStart)
        }
    }

    /// Two Managers, ordered, with compensation (BT TSD 9.3): the user sees the full result or
    /// "Nothing was changed."
    private func restoreBucket(_ bucket: Bucket, tasks: [Task], wasLastUsed: Bool) async throws {
        try await bucketManager.restore(bucket)
        if !tasks.isEmpty {
            do {
                try await taskManager.restore(tasks)
            } catch {
                // If the compensation fails too, the bucket is back without its tasks; nothing is lost.
                try? await bucketManager.delete(bucket.id)
                throw error
            }
        }
        if wasLastUsed {
            // Not surfaced: the restore stands (BT TSD 5.4 step 3).
            try? await bucketManager.setLastUsedBucketID(bucket.id)
        }
    }
}
