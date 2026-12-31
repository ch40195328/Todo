import Foundation

/// The result of a pull-in. TSD SP 6.3.
enum PullOutcome: Hashable, Sendable {
    /// The task with its new membership; nothing else changed (AC-14, AC-49).
    case updated(Task)
    /// Already in the chosen slot (AC-16); no write.
    case unchanged
}

/// Joining and leaving a sprint. Pure. TSD SP 6.3, iteration 2 subset (no expiry guard yet).
enum SprintMembershipPolicy {
    /// done: `.doneCannotBePulled` (AC-17); same slot: `.unchanged` (AC-16); other slot:
    /// `.alreadyInSprint` (AC-44); `.none`: membership at `current.start` or `current.nextSprintStart`,
    /// carried count 0 (AC-14).
    static func pull(
        task: Task,
        placement: SprintPlacement,
        slot: SprintSlot,
        schedule: SprintSchedule
    ) -> Result<PullOutcome, TaskActionError> {
        fatalError("Iteration 2 stub")
    }

    /// `.thisSprint`, `.nextSprint`: membership nil (count 0); anything else, `.doneInThisSprint`
    /// included: `.notInSprint` (AC-25, AC-65).
    static func sendBack(task: Task, placement: SprintPlacement) -> Result<Task, TaskActionError> {
        fatalError("Iteration 2 stub")
    }

    /// `.doneInThisSprint`: status `.open`, membership kept (AC-31); otherwise `.markNotDoneNotAllowed` (AC-48).
    static func markNotDone(task: Task, placement: SprintPlacement) -> Result<Task, TaskActionError> {
        fatalError("Iteration 2 stub")
    }
}
