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
        fatalError("Iteration 2 stub")
    }
}
