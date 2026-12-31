import Foundation

struct TaskID: Hashable, Sendable {
    let rawValue: UUID
}

/// One task in one bucket. TSD BT 2, iteration 1 subset: status, sprint membership, `expiredOn`,
/// the offer memory and planning memory are added by later iterations (defaulted, a shared change).
/// Shadows `_Concurrency.Task` inside the module; concurrency code writes `_Concurrency.Task`.
struct Task: Identifiable, Hashable, Sendable {
    let id: TaskID
    /// Stored trimmed, 1...maxTitleLength characters (AC-49).
    var title: String
    var effort: Effort
    var deadline: Deadline
    var bucketID: BucketID
    let createdAt: Date

    static let maxTitleLength = 120

    init(id: TaskID, title: String, effort: Effort, deadline: Deadline, bucketID: BucketID, createdAt: Date) {
        self.id = id
        self.title = title
        self.effort = effort
        self.deadline = deadline
        self.bucketID = bucketID
        self.createdAt = createdAt
    }
}
