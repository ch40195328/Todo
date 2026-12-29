import Foundation

/// S-08 copy (BT UX 4).
enum BucketDetailCopy {
    /// "Nothing in Work yet" / "Add a task to keep it here." (AC-18).
    static func emptyState(bucketName: String) -> EmptyStateDisplay {
        EmptyStateDisplay(title: "Nothing in \(bucketName) yet", message: "Add a task to keep it here.")
    }

    static let emptyStateSymbol = "tray"
    /// The "+" toolbar label and the empty-state button.
    static let newTaskTitle = "New task"
}
