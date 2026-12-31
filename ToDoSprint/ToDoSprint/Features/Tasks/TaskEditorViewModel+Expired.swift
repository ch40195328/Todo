import Foundation

/// S-12 display state of the expired variant (EX TSD 8.3; BT TSD 8.4). Track B.
extension TaskEditorViewModel {
    var isExpiredMode: Bool {
        if case .expired = mode { return true }
        return false
    }

    /// The task of an edit or expired editor; nil in new mode.
    var editedTaskID: TaskID? {
        switch mode {
        case .new: nil
        case .edit(let taskID), .expired(let taskID): taskID
        }
    }

    /// False in `.expired` (EX AC-40).
    var isDeadlineEditable: Bool {
        !isExpiredMode
    }

    /// False in `.expired` (EX AC-40).
    var isBucketEditable: Bool {
        !isExpiredMode
    }

    /// The read-only Deadline and Bucket rows; non-nil in `.expired` (DX-1) once the task has loaded.
    var expiredDetails: ExpiredDetailsDisplay? {
        guard isExpiredMode, let expiredTask, let overdue else { return nil }
        return ExpiredDetailsDisplayMapper.display(for: expiredTask, overdue: overdue, locale: locale)
    }

    /// The pushed S-11 (EX TSD 7.1): no task line; the unsaved title and effort are saved first.
    var pushedExtendHost: ExtendHost {
        ExtendHost(
            presentation: .pushed,
            beforeApply: { [weak self] in try await self?.saveBeforeExtend() },
            finish: { [weak self] in self?.extendFinished() }
        )
    }
}
