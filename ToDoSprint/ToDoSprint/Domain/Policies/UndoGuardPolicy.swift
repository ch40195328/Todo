import Foundation

/// The safety net for an undo tapped in the same moment as an invalidating action. Pure. TSD BT 6.12.
enum UndoGuardPolicy {
    /// `.deletedTask(t)`, `.completedOutsideSprint(t)`: `t.bucketID` is among `buckets`;
    /// `.deletedBucket(b, …)`: no bucket in `buckets` has `b.name` ignoring case; the suggestion cases: true.
    static func canRestore(_ payload: UndoPayload, buckets: [Bucket]) -> Bool {
        switch payload {
        case .deletedTask(let task), .completedOutsideSprint(let task):
            return buckets.contains { $0.id == task.bucketID }
        case .deletedBucket(let bucket, _, _):
            return !buckets.contains { $0.name.compare(bucket.name, options: .caseInsensitive) == .orderedSame }
        case .acceptedSuggestion, .skippedSuggestion:
            // BT TSD 6.12: the PL helper handles a missing task.
            return true
        }
    }
}
