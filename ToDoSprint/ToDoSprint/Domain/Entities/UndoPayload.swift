import Foundation

/// The snapshot needed to restore. Every undo toast of the app is one case here. TSD BT 2, with the
/// planning suggestion cases and their titles (PL TSD 13, BT 1).
enum UndoPayload: Hashable, Sendable {
    /// "Deleted “Call bank”".
    case deletedTask(Task)
    /// "Deleted “Work” and 5 tasks"; `tasks` holds every record of the bucket, any status.
    case deletedBucket(Bucket, tasks: [Task], wasLastUsed: Bool)
    /// "Marked done" (the only "Marked done" toast; BT TSD 2).
    case completedOutsideSprint(before: Task)
    /// "Added to next sprint" / "Added to this sprint" by `slot` (PL TSD 5.4 Accept).
    case acceptedSuggestion(taskID: TaskID, title: String, plannedSprintStart: CalendarDay, slot: SprintSlot)
    /// "Skipped “Tax return”" (PL TSD 5.4 Skip; decision 2026-12-28).
    case skippedSuggestion(taskID: TaskID, title: String, plannedSprintStart: CalendarDay)
}
