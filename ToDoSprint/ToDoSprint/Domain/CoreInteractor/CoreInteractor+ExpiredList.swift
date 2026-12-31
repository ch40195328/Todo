import Foundation

extension CoreInteractor: ExpiredListInteractor {
    /// EX TSD 5.5: merge `taskUpdates()`, `bucketUpdates()`, `dayUpdates()`, then `expiredItems(...)`.
    /// `markDone` and `deleteTask` are the BT `+TaskCommands` methods. Track B.
    func expiredListUpdates() -> AsyncStream<ExpiredListSnapshot> {
        fatalError("Iteration 3 stub")
    }
}
