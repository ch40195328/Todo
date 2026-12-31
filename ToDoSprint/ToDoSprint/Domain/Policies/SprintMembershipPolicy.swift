import Foundation

/// The result of a pull-in. TSD SP 6.3.
enum PullOutcome: Hashable, Sendable {
    /// The task with its new membership; nothing else changed (AC-14, AC-49).
    case updated(Task)
    /// Already in the chosen slot (AC-16); no write.
    case unchanged
}

/// Joining and leaving a sprint. Pure. TSD SP 6.3.
enum SprintMembershipPolicy {
    /// done: `.doneCannotBePulled` (AC-17); in Expired: `.expiredCannotBePulled` (AC-37, EX AC-30);
    /// same slot: `.unchanged` (AC-16); other slot:
    /// `.alreadyInSprint` (AC-44); `.none`: membership at `current.start` or `current.nextSprintStart`,
    /// carried count 0 (AC-14).
    static func pull(
        task: Task,
        placement: SprintPlacement,
        slot: SprintSlot,
        schedule: SprintSchedule
    ) -> Result<PullOutcome, TaskActionError> {
        if ExpiryPolicy.isInExpired(task) {
            return .failure(.expiredCannotBePulled)
        }
        switch (placement, slot) {
        case (.doneInThisSprint, _), (.completed, _):
            return .failure(.doneCannotBePulled)
        case (.thisSprint, .thisSprint), (.nextSprint, .nextSprint):
            return .success(.unchanged)
        case (.thisSprint, .nextSprint), (.nextSprint, .thisSprint):
            return .failure(.alreadyInSprint)
        case (.none, _):
            let current = schedule.currentSprint
            let start = slot == .thisSprint ? current.start : current.nextSprintStart
            var updated = task
            updated.sprintMembership = SprintMembership(sprintStart: start, carriedCount: 0)
            return .success(.updated(updated))
        }
    }

    /// `.thisSprint`, `.nextSprint`: membership nil (count 0); anything else, `.doneInThisSprint`
    /// included: `.notInSprint` (AC-25, AC-65).
    static func sendBack(task: Task, placement: SprintPlacement) -> Result<Task, TaskActionError> {
        switch placement {
        case .thisSprint, .nextSprint:
            var updated = task
            updated.sprintMembership = nil
            return .success(updated)
        case .none, .doneInThisSprint, .completed:
            return .failure(.notInSprint)
        }
    }

    /// `.doneInThisSprint`: status `.open`, membership kept (AC-31); otherwise `.markNotDoneNotAllowed` (AC-48).
    static func markNotDone(task: Task, placement: SprintPlacement) -> Result<Task, TaskActionError> {
        guard placement == .doneInThisSprint else { return .failure(.markNotDoneNotAllowed) }
        var updated = task
        updated.status = .open
        return .success(updated)
    }
}
