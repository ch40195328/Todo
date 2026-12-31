import Foundation

/// S-10 Expired. TSD EX 7. Streams emit the current value, then on change, equal values dropped.
@MainActor
protocol ExpiredListInteractor {
    /// Every task in Expired with its original bucket and overdue age, ordered (EX TSD 6.4); re-emitted
    /// on task, bucket and day changes. An empty snapshot is emitted, so S-10 pops (EX AC-34).
    func expiredListUpdates() -> AsyncStream<ExpiredListSnapshot>
    /// BT `+TaskCommands`; throws `PersistenceError`, `TaskActionError`.
    func markDone(_ taskID: TaskID) async throws
    /// BT `+TaskCommands`; throws `PersistenceError`, `TaskActionError`.
    func deleteTask(_ taskID: TaskID) async throws
}
