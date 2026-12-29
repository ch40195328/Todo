import Foundation

/// List order of tasks (AC-25). Pure. TSD BT 6.5 (iteration 1: `bucketOrder` only).
enum TaskOrderingPolicy {
    /// Deadline day ascending; Someday last; ties by `createdAt` ascending, then by `id`.
    static func bucketOrder(_ tasks: [Task]) -> [Task] {
        fatalError("Iteration 1 stub")
    }
}
