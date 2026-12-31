import Foundation

/// Effort sums for My Sprint (DS-4, AC-38). Pure. No limit, no warning. TSD SP 6.6.
enum SprintEffortPolicy {
    /// Sum of `EffortPolicy.hours(for:)`; `includesOpenEnded` when any task has `Effort.openEndedPoints`.
    static func total(of tasks: [Task]) -> EffortTotal {
        EffortTotal(
            hours: tasks.reduce(0) { $0 + EffortPolicy.hours(for: $1.effort) },
            includesOpenEnded: tasks.contains { EffortPolicy.isOpenEnded($0.effort) }
        )
    }

    /// `done = total(of: done)`, `total = total(of: thisSprint + done)`.
    static func summary(thisSprint: [Task], done: [Task]) -> SprintEffortSummary {
        SprintEffortSummary(done: total(of: done), total: total(of: thisSprint + done))
    }
}
