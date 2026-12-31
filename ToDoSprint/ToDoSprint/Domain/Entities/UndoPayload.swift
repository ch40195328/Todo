import Foundation

/// The snapshot needed to restore. Every undo toast of the app is one case here. TSD BT 2,
/// iteration 2 subset (the planning suggestion cases come with planning).
enum UndoPayload: Hashable, Sendable {
    /// "Deleted “Call bank”".
    case deletedTask(Task)
    /// "Deleted “Work” and 5 tasks"; `tasks` holds every record of the bucket, any status.
    case deletedBucket(Bucket, tasks: [Task], wasLastUsed: Bool)
    /// "Marked done" (the only "Marked done" toast; BT TSD 2).
    case completedOutsideSprint(before: Task)
}
