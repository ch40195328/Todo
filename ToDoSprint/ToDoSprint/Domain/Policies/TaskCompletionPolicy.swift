import Foundation

/// The result of marking a task done. TSD BT 6.8.
struct TaskCompletion: Hashable, Sendable {
    let updated: Task
    /// True only for placement `.none` (the "Marked done" toast).
    let offersUndo: Bool
}

/// Mark done (AC-28, AC-35, AC-36, AC-42; SP AC-24). Pure. TSD BT 6.8, 5.3 "Mark done".
enum TaskCompletionPolicy {
    /// `.nextSprint`: `.markDoneNotAllowedInNextSprint`. `.none`: status `.done(today)`, membership nil,
    /// `offersUndo` true. `.thisSprint`: status `.done(today)`, membership kept, `offersUndo` false.
    /// `.doneInThisSprint`, `.completed` (TSD silent; decided by Track 1): already done, so the task is
    /// returned unchanged with `offersUndo` false and the caller writes nothing.
    static func complete(
        _ task: Task,
        placement: SprintPlacement,
        today: CalendarDay
    ) -> Result<TaskCompletion, TaskActionError> {
        var updated = task
        switch placement {
        case .nextSprint:
            return .failure(.markDoneNotAllowedInNextSprint)
        case .none:
            updated.status = .done(on: today)
            updated.sprintMembership = nil
            return .success(TaskCompletion(updated: updated, offersUndo: true))
        case .thisSprint:
            updated.status = .done(on: today)
            return .success(TaskCompletion(updated: updated, offersUndo: false))
        case .doneInThisSprint, .completed:
            return .success(TaskCompletion(updated: task, offersUndo: false))
        }
    }
}
