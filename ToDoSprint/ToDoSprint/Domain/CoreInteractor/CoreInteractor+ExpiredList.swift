import Foundation

extension CoreInteractor: ExpiredListInteractor {
    /// EX TSD 5.5: merge `bucketUpdates()`, `taskUpdates()`, `dayUpdates()`, then `expiredItems(...)`.
    /// An empty snapshot is emitted too, so S-10 pops (EX AC-34). `markDone` and `deleteTask` are the BT
    /// `+TaskCommands` methods (their toasts included). Track B.
    func expiredListUpdates() -> AsyncStream<ExpiredListSnapshot> {
        expiryInputs().compactMapDistinct { catalog, today in
            let (buckets, tasks) = catalog
            return ExpiredListSnapshot(
                today: today,
                items: Self.expiredItems(tasks: tasks, buckets: buckets, today: today)
            )
        }
    }
}
