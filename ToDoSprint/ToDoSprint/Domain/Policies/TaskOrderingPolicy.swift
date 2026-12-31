import Foundation

/// List order of tasks (AC-25). Pure. TSD BT 6.5.
enum TaskOrderingPolicy {
    /// Deadline day ascending; Someday last; ties by `createdAt` ascending, then by `id`.
    static func bucketOrder(_ tasks: [Task]) -> [Task] {
        tasks.sorted(by: isOrderedBefore)
    }

    /// BT TSD 6.5 (SC TSD 13.1; EX AC-29): deadline day ascending (most overdue first), Someday last,
    /// Firm before Soft on the same day, then `createdAt` ascending, then `id`.
    static func deadlineOrderFirmFirst(_ tasks: [Task]) -> [Task] {
        tasks.sorted { lhs, rhs in
            if let left = lhs.deadline.day, let right = rhs.deadline.day, left == right,
               lhs.deadline.kind != rhs.deadline.kind {
                return lhs.deadline.kind == .firm
            }
            return isOrderedBefore(lhs, rhs)
        }
    }

    private static func isOrderedBefore(_ lhs: Task, _ rhs: Task) -> Bool {
        switch (lhs.deadline.day, rhs.deadline.day) {
        case let (left?, right?) where left != right:
            return left < right
        case (.some, .none):
            return true
        case (.none, .some):
            return false
        default:
            break
        }
        if lhs.createdAt != rhs.createdAt {
            return lhs.createdAt < rhs.createdAt
        }
        return lhs.id.rawValue.uuidString < rhs.id.rawValue.uuidString
    }
}
