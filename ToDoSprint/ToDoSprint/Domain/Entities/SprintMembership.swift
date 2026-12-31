import Foundation

/// A task belongs to at most one sprint (SP 3.4). Rules: SP TSD 6.3. TSD BT 2.
/// Iteration 2: `carriedCount` is stored, but nothing increments it yet (rollover comes later).
struct SprintMembership: Hashable, Sendable {
    /// Identifies the sprint (sprints are back to back).
    let sprintStart: CalendarDay
    var carriedCount: Int

    init(sprintStart: CalendarDay, carriedCount: Int) {
        self.sprintStart = sprintStart
        self.carriedCount = carriedCount
    }
}
