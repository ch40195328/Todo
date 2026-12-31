import Foundation

extension CoreInteractor: ExtendInteractor {
    /// EX TSD 5.4: merges task, bucket and day streams; nil when the task is gone or not in Expired,
    /// otherwise `ExtendSnapshot` with `ExpiryPolicy.quickDays(today:)` and `earliestDay = today`. Track B.
    func extendUpdates(for taskID: TaskID) -> AsyncStream<ExtendSnapshot?> {
        fatalError("Iteration 3 stub")
    }

    /// EX TSD 5.4 steps 1 to 6: `ensureDayEvaluated()`; load (missing: `.taskNotFound`);
    /// `ExpiryPolicy.extend` (errors before any write); `SprintOfferPolicy.decide(..., origin: nil, ...)`
    /// with an offered day recorded in the same write; `taskManager.update` -> `recordDataChange()`;
    /// then O-2 `.extend(bucketName:)` or `showExtendConfirmation`. Track B.
    func extend(_ taskID: TaskID, with request: ExtendRequest) async throws {
        fatalError("Iteration 3 stub")
    }
}
