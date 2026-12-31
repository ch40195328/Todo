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

/// S-02. TSD SP 2. `planningEntry` and `wrapUpCard` are defaulted in the initializer so earlier call
/// sites compile (iteration 4 stub step).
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
    /// The More menu entry (SP AC-60), from `PlanningEntryPolicy`.
    let planningEntry: PlanningEntry
    /// SC TSD 6.3 `wrapUpCardEvaluation(...).card`.
    let wrapUpCard: WrapUpCard?

    init(
        today: CalendarDay,
        sprint: Sprint,
        position: SprintPosition,
        nextSprint: Sprint,
        thisSprintTasks: [PlacedTask],
        nextSprintTasks: [PlacedTask],
        doneTasks: [PlacedTask],
        effort: SprintEffortSummary,
        nextSprintEffort: EffortTotal,
        hasPullCandidates: Bool,
        planningEntry: PlanningEntry = .planNextSprint,
        wrapUpCard: WrapUpCard? = nil
    ) {
        self.today = today
        self.sprint = sprint
        self.position = position
        self.nextSprint = nextSprint
        self.thisSprintTasks = thisSprintTasks
        self.nextSprintTasks = nextSprintTasks
        self.doneTasks = doneTasks
        self.effort = effort
        self.nextSprintEffort = nextSprintEffort
        self.hasPullCandidates = hasPullCandidates
        self.planningEntry = planningEntry
        self.wrapUpCard = wrapUpCard
    }
}

enum PersistenceError: Error, Equatable, Sendable {
    case loadFailed
    case saveFailed
}
