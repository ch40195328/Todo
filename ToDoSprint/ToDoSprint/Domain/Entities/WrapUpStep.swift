import Foundation

/// A step that the S-03 container can host. SC TSD 2.
enum WrapUpStep: Hashable, Sendable {
    /// S-03a.
    case sprintCheck
    /// S-03b, in that mode.
    case planning(PlanningEntry)
}

/// The S-03 container's lifetime. SC TSD 2.
enum WrapUpFlowStatus: Hashable, Sendable {
    case open
    /// The sprint the flow is about has ended; the sheet closes by itself.
    case ended
}
