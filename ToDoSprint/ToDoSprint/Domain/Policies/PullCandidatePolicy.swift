import Foundation

/// What the S-04 picker lists. Pure. TSD SP 6.4, iteration 2 subset (no Expired yet).
enum PullCandidatePolicy {
    /// Eligible: open, no membership, bucket exists. Grouped by bucket in creation order, empty groups
    /// left out, each ordered by `TaskOrderingPolicy.bucketOrder`; rows placed `.none`. Deadline is not a
    /// filter (AC-34). Empty: `.allInSprint` when open tasks exist but all are in a sprint, else `.noOpenTasks`.
    /// `buckets` is in creation order. Tasks whose bucket is missing are ignored (BT TSD 3).
    static func candidates(tasks: [Task], buckets: [Bucket], schedule: SprintSchedule) -> PullCandidatesSnapshot {
        let bucketIDs = Set(buckets.map(\.id))
        let open = tasks.filter { $0.status == .open && bucketIDs.contains($0.bucketID) }
        let eligible = open.filter { $0.sprintMembership == nil }
        let byBucket = Dictionary(grouping: eligible, by: \.bucketID)
        let sections = buckets.compactMap { bucket -> PullCandidateSection? in
            guard let group = byBucket[bucket.id], !group.isEmpty else { return nil }
            let rows = TaskOrderingPolicy.bucketOrder(group).map {
                PlacedTask(task: $0, placement: .none, bucketName: bucket.name)
            }
            return PullCandidateSection(bucket: bucket, tasks: rows)
        }
        guard sections.isEmpty else { return PullCandidatesSnapshot(sections: sections, emptyReason: nil) }
        let reason: PullEmptyReason = open.isEmpty ? .noOpenTasks : .allInSprint
        return PullCandidatesSnapshot(sections: [], emptyReason: reason)
    }
}
