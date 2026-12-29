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

/// Iteration 0 subset: header data only. Later iterations add sections, effort and the card.
struct MySprintSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let sprint: Sprint
    let position: SprintPosition
}

enum PersistenceError: Error, Equatable, Sendable {
    case loadFailed
    case saveFailed
}
