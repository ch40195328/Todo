import Foundation

/// "Carry to next sprint" in the check (SC 3.3; AC-6, AC-19, AC-29). Pure. SC TSD 7.3.
/// The only way to move a task from this sprint to the next.
///
/// The carried count rules (SC TSD 7.5), all in one place:
/// - carry in the check: +1 (here);
/// - sprint ends with the task undecided: +1, once however many sprints passed (`SprintRolloverPolicy`);
/// - moved in from a passed Next sprint section: kept (`SprintRolloverPolicy`, AC-49);
/// - send back to bucket, from the check or a sprint section: 0 (`SprintMembershipPolicy.sendBack`
///   clears the membership, and a nil membership stores 0; AC-40);
/// - expiry while in a sprint: 0 (`ExpiryPolicy` clears the membership; AC-50);
/// - added to a sprint: starts at 0 (`SprintMembershipPolicy.pull`);
/// - done, un-done, edited: unchanged; deleted then undone: restored with the task.
enum SprintCarryPolicy {
    /// `.thisSprint` and open: membership at `schedule.currentSprint.nextSprintStart` with
    /// `carriedCount + 1`; bucket, effort, deadline, title and planning memory unchanged.
    /// Anything else: `.noLongerUndecided`. No limit (AC-29).
    static func carry(
        _ task: Task,
        placement: SprintPlacement,
        schedule: SprintSchedule
    ) -> Result<Task, SprintCheckError> {
        guard SprintCheckPolicy.isUndecided(task, placement: placement) else {
            return .failure(.noLongerUndecided)
        }
        var updated = task
        let count = task.sprintMembership?.carriedCount ?? 0
        updated.sprintMembership = SprintMembership(
            sprintStart: schedule.currentSprint.nextSprintStart,
            carriedCount: count + 1
        )
        return .success(updated)
    }
}
