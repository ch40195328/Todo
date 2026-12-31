import Foundation

/// TSD BT 9.1. Checked in this order by `BucketNamePolicy`.
enum BucketNameError: Error, Equatable, Sendable {
    case empty
    case tooLong(limit: Int)
    case reserved
    case duplicate(existingName: String)
}

/// TSD BT 9.1. All issues of a draft are collected.
struct TaskValidationError: Error, Equatable, Sendable {
    let issues: Set<TaskValidationIssue>
}

enum TaskValidationIssue: Hashable, Sendable {
    case titleEmpty
    case titleTooLong(limit: Int)
    case deadlineDateRequired
    case deadlineDateInPast
    case bucketRequired
}

/// TSD BT 9.1 and SP TSD 9.1. The guard cases are silent in the UI (SP TSD 9.2). `PersistenceError` stays in Snapshots.swift.
enum TaskActionError: Error, Equatable, Sendable {
    case taskNotFound
    case bucketNotFound
    /// BT: Mark done on a Next sprint task (the UI never offers it, AC-42).
    case markDoneNotAllowedInNextSprint
    /// SP: no schedule exists.
    case noActiveSprint
    /// SP 6.3 pull: the task is done (AC-17).
    case doneCannotBePulled
    /// SP 6.3 pull: the task is in Expired (SP AC-37, EX AC-30).
    case expiredCannotBePulled
    /// SP 6.3 pull: the task is already in the other slot (AC-44).
    case alreadyInSprint
    /// SP 6.3 send back: the task is not in This sprint or Next sprint (AC-25, AC-65).
    case notInSprint
    /// SP 6.3 mark not done: the task is not in the Done section (AC-48).
    case markNotDoneNotAllowed
}

/// TSD BT 9.1. The toast is already gone or was ended; ignored silently by the ViewModel.
enum UndoError: Error, Equatable, Sendable {
    case noLongerAvailable
}
