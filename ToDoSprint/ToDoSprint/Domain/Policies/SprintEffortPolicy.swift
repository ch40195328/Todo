import Foundation

/// Effort sums for My Sprint (DS-4, AC-38). Pure. No limit, no warning. TSD SP 6.6.
enum SprintEffortPolicy {
    /// Sum of `EffortPolicy.hours(for:)`; `includesOpenEnded` when any task has `Effort.openEndedPoints`.
    static func total(of tasks: [Task]) -> EffortTotal {
        fatalError("Iteration 2 stub")
    }

    /// `done = total(of: done)`, `total = total(of: thisSprint + done)`.
    static func summary(thisSprint: [Task], done: [Task]) -> SprintEffortSummary {
        fatalError("Iteration 2 stub")
    }
}
