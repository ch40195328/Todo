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

/// TSD BT 9.1, iteration 1 subset (the sprint and mark-done cases come later).
/// `PersistenceError` stays in Snapshots.swift (iteration 0).
enum TaskActionError: Error, Equatable, Sendable {
    case taskNotFound
    case bucketNotFound
}
