import Foundation

/// The three choices in S-03a (SC 3.3). The order is the display order. SC TSD 2.
enum SprintCheckChoice: Hashable, Sendable, CaseIterable {
    case done
    case carryToNextSprint
    case sendBackToBucket
}

/// What S-03a lists. SC TSD 2.
struct SprintCheckSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let sprintStart: CalendarDay
    /// Undecided tasks, ordered (SC TSD 7.2); placement always `.thisSprint`.
    let items: [PlacedTask]
}

/// SC TSD 2.
enum SprintCheckUpdate: Hashable, Sendable {
    case snapshot(SprintCheckSnapshot)
    /// The sprint is no longer current, or the check period no longer applies.
    case ended
}

/// SC TSD 10. Silent in the UI; the stream shows the truth.
enum SprintCheckError: Error, Equatable, Sendable {
    /// Not in the check period, or the sprint is no longer current.
    case checkNotAvailable
    /// The task was decided, deleted or expired before the write.
    case noLongerUndecided
}
