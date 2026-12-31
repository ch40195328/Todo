import Foundation

/// Skip and accept memory, their undo, and pruning (PL 3.3; AC-7, AC-20, AC-23, AC-45). Pure. PL TSD 6.3.
/// Prune: keys earlier than `currentSprintStart` are dropped from both sets.
enum PlanningDecisionPolicy {
    /// Inserts `plannedSprintStart` into `accepted`, then prunes.
    static func markAccepted(_ task: Task, plannedSprintStart: CalendarDay, currentSprintStart: CalendarDay) -> Task {
        var updated = task
        updated.planningMemory.accepted.insert(plannedSprintStart)
        updated.planningMemory = pruned(updated.planningMemory, currentSprintStart: currentSprintStart)
        return updated
    }

    /// Inserts `plannedSprintStart` into `skipped`, then prunes. Nothing else changes.
    static func markSkipped(_ task: Task, plannedSprintStart: CalendarDay, currentSprintStart: CalendarDay) -> Task {
        var updated = task
        updated.planningMemory.skipped.insert(plannedSprintStart)
        updated.planningMemory = pruned(updated.planningMemory, currentSprintStart: currentSprintStart)
        return updated
    }

    /// Removes the key from `accepted`; if the task is open and its membership starts at
    /// `plannedSprintStart`, clears the membership. Nil if nothing changed.
    /// A done task, or one that moved to another sprint since, keeps its membership (PL TSD 14 item 2).
    static func undoAccept(_ task: Task, plannedSprintStart: CalendarDay) -> Task? {
        var updated = task
        updated.planningMemory.accepted.remove(plannedSprintStart)
        if updated.status == .open, updated.sprintMembership?.sprintStart == plannedSprintStart {
            updated.sprintMembership = nil
        }
        return updated == task ? nil : updated
    }

    /// Removes the key from `skipped`. Nil if it was absent.
    static func undoSkip(_ task: Task, plannedSprintStart: CalendarDay) -> Task? {
        guard task.planningMemory.skipped.contains(plannedSprintStart) else { return nil }
        var updated = task
        updated.planningMemory.skipped.remove(plannedSprintStart)
        return updated
    }

    /// Those sprints can never be planned again, so their keys are dropped.
    private static func pruned(_ memory: PlanningMemory, currentSprintStart: CalendarDay) -> PlanningMemory {
        PlanningMemory(
            skipped: memory.skipped.filter { $0 >= currentSprintStart },
            accepted: memory.accepted.filter { $0 >= currentSprintStart }
        )
    }
}
