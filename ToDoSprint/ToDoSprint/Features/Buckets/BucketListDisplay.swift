import Foundation

/// S-07 display models. TSD BT 8.1.
struct BucketListDisplay: Hashable, Sendable {
    /// Laid out first (EX AC-38); nil when nothing is expired (EX AC-16).
    let expiredRow: ExpiredRowDisplay?
    /// Creation order.
    let rows: [BucketRowDisplay]
    /// "Inbox is ready for your first task." when Inbox is the only bucket and no task exists (AC-17).
    let firstTaskInvitation: String?

    /// `expiredRow` defaults to nil, so the iteration 1 and 2 call sites compile.
    init(expiredRow: ExpiredRowDisplay? = nil, rows: [BucketRowDisplay], firstTaskInvitation: String?) {
        self.expiredRow = expiredRow
        self.rows = rows
        self.firstTaskInvitation = firstTaskInvitation
    }
}

/// The S-07 Expired row (BT TSD 8.1; EX UX 3): "Expired" with the system badge; no actions (EX AC-21).
/// The Expired bucket is not a `Bucket` and has no `BucketID`.
struct ExpiredRowDisplay: Hashable, Sendable {
    /// 1 or more.
    let countBadge: Int
    /// "Expired, 4 tasks" / "Expired, 1 task".
    let accessibilityLabel: String
}

/// The navigation value that pushes S-10 from the S-07 Expired row.
struct ExpiredListDestination: Hashable, Sendable {}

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
