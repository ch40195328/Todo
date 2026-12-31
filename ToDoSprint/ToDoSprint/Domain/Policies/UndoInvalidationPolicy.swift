import Foundation

/// Which bars end because their restore can no longer apply (AC-51; BT TSD 5.5). Pure. TSD BT 6.11.
enum UndoInvalidationPolicy {
    /// `.undo(.deletedTask(t))` or `.undo(.completedOutsideSprint(t))` with `t.bucketID == bucketID` or
    /// `t.id` in `deletedTaskIDs`; `.sprintOffer` whose task is in `deletedTaskIDs`; nothing else.
    static func barsEndedByBucketDeletion(
        bars: [TransientBar],
        bucketID: BucketID,
        deletedTaskIDs: Set<TaskID>
    ) -> [TransientBarID] {
        fatalError("Iteration 2 stub")
    }

    /// `.undo(.deletedBucket(b, …))` with `b.name` equal to `name` ignoring case (BT TSD 14, open point 1).
    static func barsEndedByBucketName(bars: [TransientBar], name: String) -> [TransientBarID] {
        fatalError("Iteration 2 stub")
    }
}
