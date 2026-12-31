import Foundation

/// Shared Expired helpers (EX TSD 5.1 `+ExpirySupport`): used by `+ExpiredList`, `+Extend`, `+BucketList`
/// (count and deletion summary), `+BucketDetail` (the "not expired" filter) and `+TaskEditor` (`overdue`).
/// Track B.
extension CoreInteractor {
    /// Keeps `ExpiryPolicy.isInExpired`, drops tasks whose bucket is missing (BT TSD 3), orders with
    /// `TaskOrderingPolicy.deadlineOrderFirmFirst` (no limit, EX AC-29), and sets
    /// `overdue = ExpiryPolicy.overdueAge(task, today:)`. Pure apart from the Policies, so stream
    /// transforms can call it.
    nonisolated static func expiredItems(tasks: [Task], buckets: [Bucket], today: CalendarDay) -> [ExpiredTaskItem] {
        let names = Dictionary(buckets.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        let expired = tasks.filter { ExpiryPolicy.isInExpired($0) && names[$0.bucketID] != nil }
        return TaskOrderingPolicy.deadlineOrderFirmFirst(expired).compactMap { task in
            guard let name = names[task.bucketID],
                  let overdue = ExpiryPolicy.overdueAge(task, today: today)
            else { return nil }
            return ExpiredTaskItem(task: task, bucketName: name, overdue: overdue)
        }
    }

    /// O-6 with the window from `TransientBarTimingPolicy` (through `showTransientBar`).
    func showExtendConfirmation(bucketName: String, deadline: Deadline) async {
        await showTransientBar(.extendConfirmation(bucketName: bucketName, deadline: deadline))
    }

    /// Buckets with tasks and today, re-emitted on any bucket, task or day change (EX TSD 5.4, 5.5).
    func expiryInputs() -> AsyncStream<(([Bucket], [Task]), CalendarDay)> {
        Self.mergeLatest(
            Self.mergeLatest(bucketManager.bucketUpdates(), taskManager.taskUpdates()),
            dayManager.dayUpdates()
        )
    }
}
