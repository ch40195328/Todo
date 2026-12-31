import Foundation

/// S-05 Task editor, new and edit. TSD BT 7, iteration 2 subset (no expired variant).
@MainActor
protocol TaskEditorInteractor {
    /// Today, the buckets and the default bucket; re-emitted on change.
    func newTaskContextUpdates(origin: TaskEditorOrigin) -> AsyncStream<NewTaskContext>
    /// The saved task; nil when it no longer exists.
    func taskEditorUpdates(for taskID: TaskID) -> AsyncStream<TaskEditorSnapshot?>
    /// `newBucketName` creates the bucket inline when no bucket exists (AC-30). Origin `.mySprint`
    /// lands in the active sprint, no offer (SP TSD 5.5).
    /// Throws `TaskValidationError`, `BucketNameError` (inline bucket), `PersistenceError`.
    func createTask(_ draft: TaskDraft, newBucketName: String?, origin: TaskEditorOrigin) async throws -> Task
    /// Throws `TaskValidationError`, `TaskActionError.taskNotFound`, `PersistenceError`.
    func updateTask(_ taskID: TaskID, with draft: TaskDraft) async throws -> Task
    /// BT `+TaskCommands`.
    func markDone(_ taskID: TaskID) async throws
    /// BT `+TaskCommands`.
    func deleteTask(_ taskID: TaskID) async throws
    /// SP `+SprintCommands`.
    func addToSprint(_ taskID: TaskID, slot: SprintSlot) async throws
    /// SP `+SprintCommands`.
    func sendBackToBucket(_ taskID: TaskID) async throws
    /// SP `+SprintCommands`.
    func markNotDone(_ taskID: TaskID) async throws
}
