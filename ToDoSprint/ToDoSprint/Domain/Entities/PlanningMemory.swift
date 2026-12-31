import Foundation

/// Planning decisions per planned sprint (PL TSD 2, BT TSD 2). Not a user-visible attribute.
/// Each set holds planned-sprint start days. Only Skip writes `skipped`; only Add from the list writes
/// `accepted`; undo removes the key; closing planning writes nothing (PL AC-8, AC-47).
struct PlanningMemory: Hashable, Sendable {
    var skipped: Set<CalendarDay>
    var accepted: Set<CalendarDay>

    init(skipped: Set<CalendarDay> = [], accepted: Set<CalendarDay> = []) {
        self.skipped = skipped
        self.accepted = accepted
    }

    /// The value of a newly created task.
    static let empty = PlanningMemory()
}
