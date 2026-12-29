import Foundation

/// S-07 display models. TSD BT 8.1, iteration 1 subset (no Expired row).
struct BucketListDisplay: Hashable, Sendable {
    /// Creation order.
    let rows: [BucketRowDisplay]
    /// "Inbox is ready for your first task." when Inbox is the only bucket and no task exists (AC-17).
    let firstTaskInvitation: String?
}

struct BucketRowDisplay: Identifiable, Hashable, Sendable {
    let id: BucketID
    let name: String
    /// "No tasks", "1 task", "5 tasks".
    let countText: String
}

/// O-4, built from `BucketDeletionSummary` with the O-4 copy rules (BT UX 9).
struct BucketDeletionPrompt: Hashable, Sendable {
    let bucketID: BucketID
    /// "Delete “Work”?"
    let title: String
    /// "This deletes its 3 tasks, including any in your sprint." / "It has no open tasks."
    let message: String
    /// "Delete Bucket and 5 Tasks" / "Delete Bucket and 1 Task" / "Delete Bucket".
    let confirmTitle: String
}

/// The sheets S-07 presents. Each destination is built by a builder closure (PATTERNS 7).
enum BucketListSheet: Hashable, Identifiable, Sendable {
    case bucketName(BucketNameMode)
    case taskEditor(TaskEditorLaunch)

    var id: Self { self }
}
