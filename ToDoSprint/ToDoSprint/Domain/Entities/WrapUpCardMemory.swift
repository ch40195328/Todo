import Foundation

/// What the app remembers about the card of one sprint. Persisted by `SprintManager`. SC TSD 2.
/// A value for a sprint other than the current one is stale and is treated as "no memory".
struct WrapUpCardMemory: Hashable, Sendable {
    /// Its existence means "a card exists for this sprint".
    let sprintStart: CalendarDay
    /// True after "Not now", closing S-03, or "nothing left to show"; never goes back to false.
    var isCompact: Bool
}
