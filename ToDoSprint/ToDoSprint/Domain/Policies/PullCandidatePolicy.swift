import Foundation

/// What the S-04 picker lists. Pure. TSD SP 6.4, iteration 2 subset (no Expired yet).
enum PullCandidatePolicy {
    /// Eligible: open, no membership, bucket exists. Grouped by bucket in creation order, empty groups
    /// left out, each ordered by `TaskOrderingPolicy.bucketOrder`; rows placed `.none`. Deadline is not a
    /// filter (AC-34). Empty: `.allInSprint` when open tasks exist but all are in a sprint, else `.noOpenTasks`.
    static func candidates(tasks: [Task], buckets: [Bucket], schedule: SprintSchedule) -> PullCandidatesSnapshot {
        fatalError("Iteration 2 stub")
    }
}
