import Foundation

/// The planning mode, and the My Sprint More menu label (SP AC-60). TSD SP 2, PL TSD 2.
/// From `PlanningEntryPolicy`: `.planThisSprint` on days 1 and 2 of a sprint after the first.
enum PlanningEntry: Hashable, Sendable {
    /// "Plan next sprint".
    case planNextSprint
    /// "Plan this sprint".
    case planThisSprint
}
