import Foundation

/// In memory only, held by `DayManager` (SP TSD 4.2; EX TSD 2). Set by `evaluateDay()` when a failed
/// write included an expiry; the root shows "Couldn't save" / "Some tasks couldn't be updated for today."
enum DayEvaluationIssue: Hashable, Sendable {
    case tasksNotUpdated
}

/// What `runDayEvaluation()` throws when a write fails (SP TSD 5.4 step 6): the underlying error and
/// whether the failed work included an expiry (an `expiredOn` going from nil to non-nil in the batch,
/// or pending when the schedule write failed). `evaluateDay()` sets the issue only when
/// `includesExpiry`; `ensureDayEvaluated()` rethrows `underlying` as the action's `PersistenceError`.
/// Not named in the SP TSD; the stub step fixed the shape.
struct DayEvaluationFailure: Error, Equatable, Sendable {
    let underlying: PersistenceError
    let includesExpiry: Bool
}
