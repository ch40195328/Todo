import Foundation

/// Where the task editor was opened from (TSD BT 2). Iteration 1: My Buckets only;
/// `.mySprint` is added with sprint membership.
enum TaskEditorOrigin: Hashable, Sendable {
    case myBuckets
    case bucketDetail(BucketID)
}

/// The editor's fields as typed. TSD BT 2.
struct TaskDraft: Hashable, Sendable {
    /// Raw, as typed; trimmed by `TaskDraftPolicy`.
    var title: String
    var effort: Effort
    var deadlineKind: DeadlineKind
    /// May be nil while editing; validated on save.
    var deadlineDay: CalendarDay?
    /// Nil only when no bucket exists (inline bucket, AC-30).
    var bucketID: BucketID?

    init(title: String, effort: Effort, deadlineKind: DeadlineKind, deadlineDay: CalendarDay?, bucketID: BucketID?) {
        self.title = title
        self.effort = effort
        self.deadlineKind = deadlineKind
        self.deadlineDay = deadlineDay
        self.bucketID = bucketID
    }
}

/// The output of `TaskDraftPolicy.validate` (TSD BT 6.2).
struct ValidatedTaskFields: Hashable, Sendable {
    /// Trimmed.
    let title: String
    let effort: Effort
    let deadline: Deadline
    let bucketID: BucketID
}
