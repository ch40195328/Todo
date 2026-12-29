import Foundation

/// S-05 Task editor, new and edit. TSD BT 7, iteration 1 subset (no task actions, no expired variant).
@MainActor
protocol TaskEditorInteractor {
    /// Today, the buckets and the default bucket; re-emitted on change.
    func newTaskContextUpdates(origin: TaskEditorOrigin) -> AsyncStream<NewTaskContext>
    /// The saved task; nil when it no longer exists.
    func taskEditorUpdates(for taskID: TaskID) -> AsyncStream<TaskEditorSnapshot?>
    /// `newBucketName` creates the bucket inline when no bucket exists (AC-30).
    /// Throws `TaskValidationError`, `BucketNameError` (inline bucket), `PersistenceError`.
    func createTask(_ draft: TaskDraft, newBucketName: String?, origin: TaskEditorOrigin) async throws -> Task
    /// Throws `TaskValidationError`, `TaskActionError.taskNotFound`, `PersistenceError`.
    func updateTask(_ taskID: TaskID, with draft: TaskDraft) async throws -> Task
}
