import Foundation

/// "Wrap up this sprint" | "Plan next sprint" (SC TSD 7.4 title rule). SC TSD 2.
enum WrapUpCardTitle: Hashable, Sendable {
    case wrapUpThisSprint
    case planNextSprint
}

/// Full card or compact row. SC TSD 2.
enum WrapUpCardPresentation: Hashable, Sendable {
    case full
    case compact
}

/// The card as My Sprint shows it. Fills `MySprintSnapshot.wrapUpCard`. SC TSD 2.
struct WrapUpCard: Hashable, Sendable {
    let sprintStart: CalendarDay
    let title: WrapUpCardTitle
    let presentation: WrapUpCardPresentation
    /// Undecided tasks of the active sprint (`SprintCheckPolicy`).
    let unfinishedCount: Int
    /// `nextSprintSuggestions(...).count` (PL TSD 3).
    let suggestionCount: Int
    /// Start rule (SC TSD 7.4), evaluated on the same data.
    let startStep: WrapUpStep

    var isNothingLeft: Bool { unfinishedCount == 0 && suggestionCount == 0 }
}

/// Output of `WrapUpCardPolicy`: what to show and what (if anything) to remember. SC TSD 2.
struct WrapUpCardEvaluation: Hashable, Sendable {
    let card: WrapUpCard?
    /// Nil: the stored memory is already right.
    let memoryToRecord: WrapUpCardMemory?
}
