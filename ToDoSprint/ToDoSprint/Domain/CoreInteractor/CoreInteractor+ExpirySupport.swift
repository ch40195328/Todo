import Foundation

/// Shared Expired helpers (EX TSD 5.1 `+ExpirySupport`): used by `+ExpiredList`, `+BucketList` (count
/// and deletion summary), `+BucketDetail` (the "not expired" filter) and `+TaskEditor` (`overdue`). Track B.
extension CoreInteractor {
    /// Keeps `ExpiryPolicy.isInExpired`, drops tasks whose bucket is missing (BT TSD 3), orders with
    /// `TaskOrderingPolicy.deadlineOrderFirmFirst` (no limit, EX AC-29), and sets
    /// `overdue = ExpiryPolicy.overdueAge(task, today:)`. Pure apart from the Policies, so stream
    /// transforms can call it.
    nonisolated static func expiredItems(tasks: [Task], buckets: [Bucket], today: CalendarDay) -> [ExpiredTaskItem] {
        fatalError("Iteration 3 stub")
    }

    /// O-6 with the window from `TransientBarTimingPolicy` (through `showTransientBar`).
    func showExtendConfirmation(bucketName: String, deadline: Deadline) async {
        fatalError("Iteration 3 stub")
    }
}
