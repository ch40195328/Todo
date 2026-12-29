import Foundation

/// The editor's field values, compared with the values it opened with (`hasUnsavedChanges`, O-7).
struct TaskEditorFields: Hashable, Sendable {
    var title: String
    var effort: Effort
    var deadlineKind: DeadlineKind
    var deadlineDay: CalendarDay?
    var bucketID: BucketID?
    var newBucketName: String

    init(
        title: String,
        effort: Effort,
        deadlineKind: DeadlineKind,
        deadlineDay: CalendarDay?,
        bucketID: BucketID?,
        newBucketName: String
    ) {
        self.title = title
        self.effort = effort
        self.deadlineKind = deadlineKind
        self.deadlineDay = deadlineDay
        self.bucketID = bucketID
        self.newBucketName = newBucketName
    }

    /// The saved values of `task`.
    init(task: Task) {
        self.init(
            title: task.title,
            effort: task.effort,
            deadlineKind: task.deadline.kind,
            deadlineDay: task.deadline.day,
            bucketID: task.bucketID,
            newBucketName: ""
        )
    }

    /// The draft sent on save; the title is raw (trimmed by the interactor), Someday sends no day.
    var draft: TaskDraft {
        TaskDraft(
            title: title,
            effort: effort,
            deadlineKind: deadlineKind,
            deadlineDay: deadlineKind == .someday ? nil : deadlineDay,
            bucketID: bucketID
        )
    }
}
