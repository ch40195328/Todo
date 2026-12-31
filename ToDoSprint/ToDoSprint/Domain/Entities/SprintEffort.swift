import Foundation

/// An effort sum (DS-4). TSD SP 2.
struct EffortTotal: Hashable, Sendable {
    /// A 10-point task counts as 10.
    let hours: Int
    /// A 10h+ task is in the sum, so it is shown with "+".
    let includesOpenEnded: Bool

    static let zero = EffortTotal(hours: 0, includesOpenEnded: false)
}

/// "9 of 18h done" (AC-38); no capacity, no limit. TSD SP 2.
struct SprintEffortSummary: Hashable, Sendable {
    /// The Done section.
    let done: EffortTotal
    /// This sprint plus Done.
    let total: EffortTotal

    static let zero = SprintEffortSummary(done: .zero, total: .zero)
}
