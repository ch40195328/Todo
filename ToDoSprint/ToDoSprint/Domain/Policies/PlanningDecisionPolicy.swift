import Foundation

/// Skip and accept memory, their undo, and pruning (PL 3.3; AC-7, AC-20, AC-23, AC-45). Pure. PL TSD 6.3.
/// Prune: keys earlier than `currentSprintStart` are dropped from both sets.
enum PlanningDecisionPolicy {
    /// Inserts `plannedSprintStart` into `accepted`, then prunes.
    static func markAccepted(_ task: Task, plannedSprintStart: CalendarDay, currentSprintStart: CalendarDay) -> Task {
        fatalError("Iteration 4 stub")
    }

    /// Inserts `plannedSprintStart` into `skipped`, then prunes. Nothing else changes.
    static func markSkipped(_ task: Task, plannedSprintStart: CalendarDay, currentSprintStart: CalendarDay) -> Task {
        fatalError("Iteration 4 stub")
    }

    /// Removes the key from `accepted`; if the task is open and its membership starts at
    /// `plannedSprintStart`, clears the membership. Nil if nothing changed.
    static func undoAccept(_ task: Task, plannedSprintStart: CalendarDay) -> Task? {
        fatalError("Iteration 4 stub")
    }

    /// Removes the key from `skipped`. Nil if it was absent.
    static func undoSkip(_ task: Task, plannedSprintStart: CalendarDay) -> Task? {
        fatalError("Iteration 4 stub")
    }
}
