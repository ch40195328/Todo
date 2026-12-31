import Foundation

/// One planning screen: the mode and the sprint being planned. Fixed while the screen is open. PL TSD 2.
struct PlanningTarget: Hashable, Sendable {
    let mode: PlanningEntry
    let plannedSprintStart: CalendarDay
}

/// PL 3.2. Built by `PlanningWindowPolicy`.
struct PlanningWindow: Hashable, Sendable {
    let target: PlanningTarget
    let plannedSprint: Sprint
    /// Next mode: `plannedSprint.start`; this mode: today.
    let firstDay: CalendarDay
    /// `plannedSprint.lastDay`, inclusive (PL AC-31).
    let lastDay: CalendarDay
    /// `.nextSprint` | `.thisSprint`: where Add and the picker put tasks.
    let slot: SprintSlot

    /// `firstDay <= day <= lastDay` (a pure shape rule, PL TSD 2).
    func contains(_ day: CalendarDay) -> Bool {
        firstDay <= day && day <= lastDay
    }
}

/// PL TSD 2.
struct PlanningSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let window: PlanningWindow
    /// Ordered (PL TSD 6.2); placement always `.none`.
    let suggestions: [PlacedTask]
    /// "+" when a 10h+ task is counted (DS-4).
    let total: EffortTotal
    /// A list Add or a Skip is recorded for this planned sprint.
    let hasHandledSuggestions: Bool
    /// False: the "No tasks yet" state (PL 3.6).
    let hasAnyTask: Bool
}

/// PL TSD 2.
enum PlanningUpdate: Hashable, Sendable {
    case snapshot(PlanningSnapshot)
    /// The mode for the day changed or the planned sprint moved.
    case ended
}

/// PL TSD 9. Silent in the UI; the stream shows the truth.
enum PlanningError: Error, Equatable, Sendable {
    /// The target's window no longer applies.
    case planningEnded
    /// The task stopped being a suggestion before the write.
    case noLongerSuggested
}
