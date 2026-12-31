import Foundation

/// Moves unfinished sprint tasks into the current sprint after a rollover. Pure. TSD SP 6.2.
enum SprintRolloverPolicy {
    /// Applies only to an open task with `expiredOn == nil` and `membership.sprintStart <
    /// schedule.currentSprint.start`; `previous = schedule.previousSprintStart`:
    /// - `sprintStart <= previous` (unfinished): `sprintStart = current.start`, `carriedCount += 1`, once
    ///   however many sprints passed (AC-41);
    /// - `sprintStart > previous` (it sat in a passed Next sprint section): `sprintStart = current.start`,
    ///   count unchanged (AC-57).
    /// Unchanged: done tasks (AC-32), tasks with no membership (AC-15), tasks at or after `current.start`.
    /// Idempotent.
    static func normalize(_ task: Task, schedule: SprintSchedule) -> Task {
        let currentStart = schedule.currentSprint.start
        guard
            task.status == .open,
            task.expiredOn == nil,
            let membership = task.sprintMembership,
            membership.sprintStart < currentStart
        else { return task }
        let wasUnfinished = schedule.previousSprintStart.map { membership.sprintStart <= $0 } ?? false
        var normalized = task
        normalized.sprintMembership = SprintMembership(
            sprintStart: currentStart,
            carriedCount: membership.carriedCount + (wasUnfinished ? 1 : 0)
        )
        return normalized
    }
}
