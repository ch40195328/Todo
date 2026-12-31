import Foundation

/// The three My Sprint sections. TSD SP 6.5.
struct SprintBoardSections: Hashable, Sendable {
    let thisSprint: [PlacedTask]
    let nextSprint: [PlacedTask]
    let done: [PlacedTask]
}

/// Splits placed tasks into the My Sprint sections. Pure. TSD SP 6.5.
enum SprintBoardPolicy {
    /// By placement (`.none` and `.completed` are left out), each section ordered with
    /// `TaskOrderingPolicy.bucketOrder` (AC-39, AC-63). Done is always expanded (DS-2).
    static func split(_ placed: [PlacedTask]) -> SprintBoardSections {
        SprintBoardSections(
            thisSprint: ordered(placed.filter { $0.placement == .thisSprint }),
            nextSprint: ordered(placed.filter { $0.placement == .nextSprint }),
            done: ordered(placed.filter { $0.placement == .doneInThisSprint })
        )
    }

    /// `TaskOrderingPolicy.bucketOrder` applied to the tasks, keeping each task's placement and bucket name.
    private static func ordered(_ placed: [PlacedTask]) -> [PlacedTask] {
        let byID = Dictionary(placed.map { ($0.task.id, $0) }, uniquingKeysWith: { first, _ in first })
        return TaskOrderingPolicy.bucketOrder(placed.map(\.task)).compactMap { byID[$0.id] }
    }
}
