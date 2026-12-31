import Foundation

struct TaskID: Hashable, Sendable {
    let rawValue: UUID
}

/// One task in one bucket. TSD BT 2, iteration 2 subset: `expiredOn` and the planning memory are
/// added by later iterations (defaulted, a shared change).
/// Shadows `_Concurrency.Task` inside the module; concurrency code writes `_Concurrency.Task`.
struct Task: Identifiable, Hashable, Sendable {
    let id: TaskID
    /// Stored trimmed, 1...maxTitleLength characters (AC-49).
    var title: String
    var effort: Effort
    var deadline: Deadline
    var bucketID: BucketID
    var status: TaskStatus
    /// SP TSD; nil means in no sprint.
    var sprintMembership: SprintMembership?
    /// "Add to this sprint?" memory (BT TSD 6.6).
    var ignoredSprintOfferDays: Set<CalendarDay>
    let createdAt: Date

    static let maxTitleLength = 120

    /// The defaults are the values of a newly created task (BT TSD 5.3 "Create task" step 4).
    init(
        id: TaskID,
        title: String,
        effort: Effort,
        deadline: Deadline,
        bucketID: BucketID,
        status: TaskStatus = .open,
        sprintMembership: SprintMembership? = nil,
        ignoredSprintOfferDays: Set<CalendarDay> = [],
        createdAt: Date
    ) {
        self.id = id
        self.title = title
        self.effort = effort
        self.deadline = deadline
        self.bucketID = bucketID
        self.status = status
        self.sprintMembership = sprintMembership
        self.ignoredSprintOfferDays = ignoredSprintOfferDays
        self.createdAt = createdAt
    }
}
