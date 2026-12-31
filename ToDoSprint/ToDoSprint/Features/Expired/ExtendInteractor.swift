import Foundation

/// S-11 Extend, a sheet from S-10 or pushed inside S-12. TSD EX 7. No undo, no suggested date.
@MainActor
protocol ExtendInteractor {
    /// Nil when the task is gone or no longer in Expired (also right after a successful extension);
    /// re-emitted at midnight with new quick days and lower bound.
    func extendUpdates(for taskID: TaskID) -> AsyncStream<ExtendSnapshot?>
    /// One write; then exactly one bar (O-2 Extend form or O-6). Throws `ExtendError`,
    /// `TaskActionError`, `PersistenceError`.
    func extend(_ taskID: TaskID, with request: ExtendRequest) async throws
}
