import Foundation

/// Where a task sits relative to the current sprint. Computed by `SprintPlacementPolicy`. TSD BT 2.
enum SprintPlacement: Hashable, Sendable {
    /// Open, in no sprint.
    case none
    /// Open, in the active sprint.
    case thisSprint
    /// Open, in the Next sprint section.
    case nextSprint
    /// Done, shown in the Done section.
    case doneInThisSprint
    /// Done outside a sprint, or done in a past sprint: never listed (AC-36).
    case completed
}

/// The two pull-in choices (AC-38). TSD BT 2.
enum SprintSlot: Hashable, Sendable {
    case thisSprint
    case nextSprint
}
