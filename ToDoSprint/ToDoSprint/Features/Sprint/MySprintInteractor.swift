import Foundation

/// S-02 My Sprint. TSD SP 7, iteration 2 subset (no wrap-up card yet).
@MainActor
protocol MySprintInteractor {
    /// The current snapshot, then on every relevant change; equal consecutive values dropped.
    func mySprintUpdates() -> AsyncStream<MySprintSnapshot>
    /// BT `+TaskCommands`. This sprint: moves to Done, no toast (AC-24). Throws `TaskActionError`, `PersistenceError`.
    func markDone(_ taskID: TaskID) async throws
    /// SP `+SprintCommands` (AC-31). Throws `TaskActionError`, `PersistenceError`.
    func markNotDone(_ taskID: TaskID) async throws
    /// SP `+SprintCommands`; no toast (AC-25, AC-64). Throws `TaskActionError`, `PersistenceError`.
    func sendBackToBucket(_ taskID: TaskID) async throws
    /// BT `+TaskCommands`; no confirmation, undo toast (AC-35). Throws `TaskActionError`, `PersistenceError`.
    func deleteTask(_ taskID: TaskID) async throws
}
