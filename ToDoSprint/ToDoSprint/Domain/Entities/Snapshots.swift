import Foundation

enum AppRoute: Hashable, Sendable {
    /// No schedule exists yet (SP AC-1, AC-4).
    case onboarding
    /// A schedule exists.
    case main
}

/// One row of the onboarding list: a length and the last day of a sprint that starts today.
struct SprintLengthOption: Hashable, Sendable {
    let length: SprintLength
    let lastDay: CalendarDay
}

struct OnboardingSnapshot: Hashable, Sendable {
    let today: CalendarDay
    /// One option per allowed length, 1...4 weeks.
    let options: [SprintLengthOption]
}

/// S-02. TSD SP 2, iteration 2 subset: no `planningEntry`, no `wrapUpCard` (later iterations add them).
struct MySprintSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let sprint: Sprint
    let position: SprintPosition
    /// Starts `sprint.nextSprintStart`, length `schedule.nextLength`.
    let nextSprint: Sprint
    /// Ordered (SP TSD 6.5).
    let thisSprintTasks: [PlacedTask]
    /// Ordered (SP TSD 6.5, AC-63).
    let nextSprintTasks: [PlacedTask]
    /// Ordered (SP TSD 6.5).
    let doneTasks: [PlacedTask]
    let effort: SprintEffortSummary
    /// The Next sprint section header.
    let nextSprintEffort: EffortTotal
    /// "Add existing tasks" in the empty states (AC-18).
    let hasPullCandidates: Bool
}

enum PersistenceError: Error, Equatable, Sendable {
    case loadFailed
    case saveFailed
}
