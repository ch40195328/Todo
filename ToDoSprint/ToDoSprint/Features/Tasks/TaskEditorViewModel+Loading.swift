import Foundation

/// Pure loading and saving steps of S-05 (TSD BT 8.4). The ViewModel applies their results to its
/// own state, so these never touch it.
extension TaskEditorViewModel {
    /// How a failed save is shown.
    enum SaveFailure: Equatable {
        /// Inline messages under the fields (AC-7, AC-9, AC-23, AC-24).
        case validation(TaskEditorMessages)
        /// The S-09 message for the inline bucket name (AC-30).
        case bucketName(String)
        /// The edited task no longer exists: the sheet closes.
        case taskGone
        /// O-5 text variant; every field keeps its value (AC-20).
        case writeFailed
    }

    /// The bucket chip menu, in creation order.
    static func bucketOptions(for buckets: [Bucket]) -> [BucketOption] {
        buckets.map { BucketOption(id: $0.id, name: $0.name) }
    }

    /// New mode: a chosen bucket that still exists is kept; an empty or vanished choice takes the
    /// context's default bucket (AC-6, AC-12, AC-41).
    static func bucketID(keeping current: BucketID?, in context: NewTaskContext) -> BucketID? {
        let isChoiceValid = current.map { id in context.buckets.contains { $0.id == id } } ?? false
        return isChoiceValid ? current : context.defaultBucketID
    }

    /// Create (new mode, with the inline bucket name while it shows) or update (edit mode).
    static func submit(
        _ fields: TaskEditorFields,
        inlineBucketName: String?,
        mode: TaskEditorMode,
        to interactor: any TaskEditorInteractor
    ) async throws {
        switch mode {
        case .new(let origin):
            _ = try await interactor.createTask(fields.draft, newBucketName: inlineBucketName, origin: origin)
        case .edit(let taskID):
            _ = try await interactor.updateTask(taskID, with: fields.draft)
        case .expired:
            // Title and effort only (EX TSD 5.8); Track B.
            fatalError("Iteration 3 stub")
        }
    }

    static func saveFailure(for error: any Error) -> SaveFailure {
        if let error = error as? TaskValidationError {
            return .validation(TaskEditorMessages(error))
        }
        if let error = error as? BucketNameError {
            return .bucketName(BucketNameMessage.text(for: error))
        }
        if case .taskNotFound? = error as? TaskActionError {
            return .taskGone
        }
        return .writeFailed
    }
}
