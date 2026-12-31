import Foundation

/// One bucket's eligible tasks in the S-04 picker. TSD SP 2.
struct PullCandidateSection: Hashable, Sendable {
    let bucket: Bucket
    /// Ordered by `TaskOrderingPolicy.bucketOrder`.
    let tasks: [PlacedTask]
}

/// Why the picker has nothing to list (SP UX 4.3). TSD SP 2, 6.4.
/// Iteration 2: no task is in Expired yet, so only `.noOpenTasks` and `.allInSprint` occur.
enum PullEmptyReason: Hashable, Sendable {
    case noOpenTasks
    case allInSprint
    case onlyExpired
    case inSprintOrExpired
}

/// What S-04 lists. TSD SP 2.
struct PullCandidatesSnapshot: Hashable, Sendable {
    /// Bucket creation order, empty groups left out; empty exactly when `emptyReason != nil`.
    let sections: [PullCandidateSection]
    let emptyReason: PullEmptyReason?
}
