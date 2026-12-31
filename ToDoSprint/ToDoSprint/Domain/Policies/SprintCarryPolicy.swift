import Foundation

/// "Carry to next sprint" in the check (SC 3.3; AC-6, AC-19, AC-29). Pure. SC TSD 7.3.
/// The only way to move a task from this sprint to the next. The carried count rules are SC TSD 7.5.
enum SprintCarryPolicy {
    /// `.thisSprint` and open: membership at `schedule.currentSprint.nextSprintStart` with
    /// `carriedCount + 1`; bucket, effort, deadline, title and planning memory unchanged.
    /// Anything else: `.noLongerUndecided`. No limit (AC-29).
    static func carry(
        _ task: Task,
        placement: SprintPlacement,
        schedule: SprintSchedule
    ) -> Result<Task, SprintCheckError> {
        fatalError("Iteration 4 stub")
    }
}
