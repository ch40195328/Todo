import Foundation

/// S-12 display state of the expired variant (EX TSD 8.3; BT TSD 8.4). Track B.
extension TaskEditorViewModel {
    var isExpiredMode: Bool {
        if case .expired = mode { return true }
        return false
    }

    /// False in `.expired` (EX AC-40).
    var isDeadlineEditable: Bool {
        fatalError("Iteration 3 stub")
    }

    /// False in `.expired` (EX AC-40).
    var isBucketEditable: Bool {
        fatalError("Iteration 3 stub")
    }

    /// The read-only Deadline and Bucket rows; non-nil in `.expired` (DX-1).
    var expiredDetails: ExpiredDetailsDisplay? {
        fatalError("Iteration 3 stub")
    }
}
