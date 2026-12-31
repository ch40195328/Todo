import Foundation

/// The day evaluation (SP TSD 5.4): advance the schedule, expire, then carry, written with
/// compare-and-set so a user edit during an evaluation is never overwritten. Idempotent; never a data
/// change, so it never ends a toast (SP TSD 5.2). Helpers for `+AppLaunch`, `+SprintCommands`,
/// `+TaskCommands`, `+TaskEditor`, `+Undo` and `+Extend`. Track A.
extension CoreInteractor {
    /// SP TSD 5.4 steps 1 to 6. No schedule (before onboarding): returns. Step 2
    /// `SprintWindowPolicy.advance` -> `sprintManager.replaceSchedule(expected:with:)`, re-read and repeat
    /// on false, at most 3 times. Step 3 per task `ExpiryPolicy.expire` then
    /// `SprintRolloverPolicy.normalize(_, schedule: advanced)`. Step 4 `taskManager.replaceIfUnchanged`,
    /// skipped IDs recomputed and retried at most 3 times. Step 5 on success
    /// `dayManager.setEvaluationIssue(nil)`. A failed write throws `DayEvaluationFailure`.
    func runDayEvaluation() async throws {
        fatalError("Iteration 3 stub")
    }

    /// Never throws. Used by launch, the day loop, `retryDayEvaluation()` and after every undo restore
    /// (BT TSD 5.4.1). A failure is logged; when it included an expiry it sets
    /// `.tasksNotUpdated` (EX AC-52); rollover-only failures stay silent.
    func evaluateDay() async {
        fatalError("Iteration 3 stub")
    }

    /// Before every user command: when `schedule.evaluatedThrough < today`, runs `runDayEvaluation()`
    /// and rethrows its failure as the action's `PersistenceError`; the issue is not set.
    func ensureDayEvaluated() async throws {
        fatalError("Iteration 3 stub")
    }

    /// `ensureDayEvaluated()`, then the schedule, or `TaskActionError.noActiveSprint`.
    func currentSchedule() async throws -> SprintSchedule {
        fatalError("Iteration 3 stub")
    }
}
