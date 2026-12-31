import Foundation

/// Task commands shared by several feature protocols (BT TSD 5.1): one method satisfies the identical
/// requirement in `BucketDetailInteractor`, `TaskEditorInteractor` and `MySprintInteractor`. Track 1.
extension CoreInteractor {
    /// BT TSD 5.3 "Mark done" (AC-28, AC-35, AC-36, AC-42; SP AC-24): `TaskCompletionPolicy`; in no sprint
    /// shows the "Marked done" undo toast; in the active sprint moves to Done with no toast.
    /// Throws `TaskActionError`, `PersistenceError`.
    func markDone(_ taskID: TaskID) async throws {
        fatalError("Iteration 2 stub")
    }

    /// BT TSD 5.3 "Delete task" (AC-15, AC-27; SP AC-35): snapshot, delete, `recordDataChange()`,
    /// `showUndo(.deletedTask(snapshot))`. No confirmation. Throws `TaskActionError`, `PersistenceError`.
    func deleteTask(_ taskID: TaskID) async throws {
        fatalError("Iteration 2 stub")
    }
}
