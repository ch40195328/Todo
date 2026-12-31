import Foundation

/// Domain -> display for S-07 and O-4. Copy: BT UX 3 and 9, TSD BT 8.1. Pure.
enum BucketListDisplayMapper {
    /// "No buckets" / "Buckets keep your tasks organised. Every task lives in one." (AC-31).
    static let noBuckets = EmptyStateDisplay(
        title: "No buckets",
        message: "Buckets keep your tasks organised. Every task lives in one."
    )

    /// Nil when there are no buckets (the No buckets state).
    static func display(for snapshot: BucketListSnapshot) -> BucketListDisplay? {
        guard !snapshot.buckets.isEmpty else { return nil }
        let rows = snapshot.buckets.map { summary in
            BucketRowDisplay(
                id: summary.bucket.id,
                name: summary.bucket.name,
                countText: countText(summary.openTaskCount)
            )
        }
        let isExpiredEmpty = snapshot.expiredTaskCount == 0
        return BucketListDisplay(
            expiredRow: expiredRow(count: snapshot.expiredTaskCount),
            rows: rows,
            firstTaskInvitation: isExpiredEmpty ? invitation(for: snapshot.buckets) : nil
        )
    }

    /// "No tasks", "1 task", "5 tasks".
    static func countText(_ count: Int) -> String {
        switch count {
        case 0: "No tasks"
        case 1: "1 task"
        default: "\(count) tasks"
        }
    }

    /// The S-07 Expired row: nil at 0 (EX AC-16, AC-34), otherwise the badge and "Expired, 4 tasks" /
    /// "Expired, 1 task" (EX AC-24). Track B.
    static func expiredRow(count: Int) -> ExpiredRowDisplay? {
        guard count > 0 else { return nil }
        let tasks = count == 1 ? "1 task" : "\(count) tasks"
        return ExpiredRowDisplay(countBadge: count, accessibilityLabel: "Expired, \(tasks)")
    }

    /// "Inbox is ready for your first task." when Inbox is the only bucket and it has no tasks (AC-17;
    /// BT UX 3: "whenever Inbox is the only bucket and the app holds no tasks at all"). Inbox is the
    /// bucket named exactly `Bucket.inboxName`: a lone empty bucket with any other name, such as one made
    /// after Inbox was deleted or a renamed Inbox, shows the plain list instead.
    static func invitation(for buckets: [BucketSummary]) -> String? {
        guard buckets.count == 1, let only = buckets.first, only.openTaskCount == 0,
              only.bucket.name == Bucket.inboxName else { return nil }
        return "\(Bucket.inboxName) is ready for your first task."
    }

    /// O-4 with the parts that are zero left out (BT UX 9; EX AC-32): "This deletes 5 tasks: 3 in this
    /// bucket and 2 in Expired, including any in your sprint." / open only / "This deletes its 2 tasks in
    /// Expired." / "It has no open tasks.", plus the Done-section line when it applies.
    static func deletionPrompt(bucketID: BucketID, summary: BucketDeletionSummary) -> BucketDeletionPrompt {
        let count = summary.deletedTaskCount
        let message = deletionMessage(open: summary.openTaskCount, expired: summary.expiredTaskCount)
        let confirmTitle: String = switch count {
        case 0: "Delete Bucket"
        case 1: "Delete Bucket and 1 Task"
        default: "Delete Bucket and \(count) Tasks"
        }
        let fullMessage = summary.doneInSprintCount > 0
            ? "\(message) Its done tasks leave your sprint's Done section."
            : message
        return BucketDeletionPrompt(
            bucketID: bucketID,
            title: "Delete “\(summary.bucketName)”?",
            message: fullMessage,
            confirmTitle: confirmTitle
        )
    }

    private static func deletionMessage(open: Int, expired: Int) -> String {
        switch (open, expired) {
        case (0, 0):
            "It has no open tasks."
        case (1, 0):
            "This deletes its 1 task, including if it's in your sprint."
        case (_, 0):
            "This deletes its \(open) tasks, including any in your sprint."
        case (0, 1):
            "This deletes its 1 task in Expired."
        case (0, _):
            "This deletes its \(expired) tasks in Expired."
        default:
            "This deletes \(open + expired) tasks: \(open) in this bucket and \(expired) in Expired, including any in your sprint."
        }
    }
}
