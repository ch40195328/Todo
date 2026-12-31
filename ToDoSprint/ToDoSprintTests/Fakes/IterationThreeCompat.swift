import Foundation
@testable import ToDoSprint

/// Keeps the iteration 0 to 2 fakes compiling after the iteration 3 stubs added protocol members
/// (stub step; no test work). Test-target defaults only: they never apply to production types. A fake
/// that needs real behaviour declares the member itself, which then takes precedence.
extension DayManager {
    /// No issue is ever recorded.
    func setEvaluationIssue(_ issue: DayEvaluationIssue?) async {}

    /// Nil once, then finishes.
    func evaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?> {
        let (stream, continuation) = AsyncStream<DayEvaluationIssue?>.makeStream()
        continuation.yield(nil)
        continuation.finish()
        return stream
    }
}

extension SprintManager {
    /// Always a lost compare-and-set: nothing is written.
    func replaceSchedule(expected: SprintSchedule, with updated: SprintSchedule) async throws -> Bool {
        false
    }
}

extension TaskManager {
    /// Nothing is written: every replacement is reported as skipped.
    func replaceIfUnchanged(_ replacements: [TaskReplacement]) async throws -> Set<TaskID> {
        Set(replacements.map(\.updated.id))
    }
}

extension AppLaunchInteractor {
    /// Nil once, then finishes.
    func dayEvaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?> {
        let (stream, continuation) = AsyncStream<DayEvaluationIssue?>.makeStream()
        continuation.yield(nil)
        continuation.finish()
        return stream
    }

    func retryDayEvaluation() async {}

    func dismissDayEvaluationIssue() async {}
}
