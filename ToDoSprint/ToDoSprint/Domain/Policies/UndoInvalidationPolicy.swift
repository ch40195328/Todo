import Foundation

/// Which bars end because their restore can no longer apply (AC-51; BT TSD 5.5). Pure. TSD BT 6.11.
enum UndoInvalidationPolicy {
    /// `.undo(.deletedTask(t))` or `.undo(.completedOutsideSprint(t))` with `t.bucketID == bucketID` or
    /// `t.id` in `deletedTaskIDs`; `.sprintOffer`, `.acceptedSuggestion` and `.skippedSuggestion` whose task
    /// is in `deletedTaskIDs`; nothing else.
    static func barsEndedByBucketDeletion(
        bars: [TransientBar],
        bucketID: BucketID,
        deletedTaskIDs: Set<TaskID>
    ) -> [TransientBarID] {
        bars.filter { bar in
            switch bar.kind {
            case .undo(.deletedTask(let task)), .undo(.completedOutsideSprint(let task)):
                return task.bucketID == bucketID || deletedTaskIDs.contains(task.id)
            case .undo(.deletedBucket):
                return false
            case .undo(.acceptedSuggestion(let taskID, _, _, _)), .undo(.skippedSuggestion(let taskID, _, _)):
                // BT TSD 6.11: ended when its task was deleted with the bucket.
                return deletedTaskIDs.contains(taskID)
            case .sprintOffer(let taskID, _, _):
                return deletedTaskIDs.contains(taskID)
            case .extendConfirmation:
                // BT TSD 6.11: extend confirmations are never ended by a bucket deletion.
                return false
            }
        }
        .map(\.id)
    }

    /// `.undo(.deletedBucket(b, …))` with `b.name` equal to `name` ignoring case (BT TSD 14, open point 1).
    static func barsEndedByBucketName(bars: [TransientBar], name: String) -> [TransientBarID] {
        bars.filter { bar in
            guard case .undo(.deletedBucket(let bucket, _, _)) = bar.kind else { return false }
            return bucket.name.compare(name, options: .caseInsensitive) == .orderedSame
        }
        .map(\.id)
    }
}
