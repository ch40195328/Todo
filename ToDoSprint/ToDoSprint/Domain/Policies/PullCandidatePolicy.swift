import Foundation

/// What the S-04 picker lists. Pure. TSD SP 6.4.
enum PullCandidatePolicy {
    /// Eligible: open, no membership, not in Expired (SP AC-37, EX AC-30), bucket exists. Grouped by
    /// bucket in creation order, empty groups left out, each ordered by `TaskOrderingPolicy.bucketOrder`;
    /// rows placed `.none`. Deadline is not a filter (AC-34). Empty reason: nothing in a sprint and
    /// nothing expired: `.noOpenTasks`; only in a sprint: `.allInSprint`; only expired: `.onlyExpired`;
    /// both: `.inSprintOrExpired`. `buckets` is in creation order. Tasks whose bucket is missing are
    /// ignored (BT TSD 3).
    static func candidates(tasks: [Task], buckets: [Bucket], schedule: SprintSchedule) -> PullCandidatesSnapshot {
        let bucketIDs = Set(buckets.map(\.id))
        let open = tasks.filter { $0.status == .open && bucketIDs.contains($0.bucketID) }
        let expired = open.filter(ExpiryPolicy.isInExpired)
        let inSprint = open.filter { $0.sprintMembership != nil && !ExpiryPolicy.isInExpired($0) }
        let eligible = open.filter { $0.sprintMembership == nil && !ExpiryPolicy.isInExpired($0) }
        let byBucket = Dictionary(grouping: eligible, by: \.bucketID)
        let sections = buckets.compactMap { bucket -> PullCandidateSection? in
            guard let group = byBucket[bucket.id], !group.isEmpty else { return nil }
            let rows = TaskOrderingPolicy.bucketOrder(group).map {
                PlacedTask(task: $0, placement: .none, bucketName: bucket.name)
            }
            return PullCandidateSection(bucket: bucket, tasks: rows)
        }
        guard sections.isEmpty else { return PullCandidatesSnapshot(sections: sections, emptyReason: nil) }
        let reason: PullEmptyReason = switch (inSprint.isEmpty, expired.isEmpty) {
        case (true, true): .noOpenTasks
        case (false, true): .allInSprint
        case (true, false): .onlyExpired
        case (false, false): .inSprintOrExpired
        }
        return PullCandidatesSnapshot(sections: [], emptyReason: reason)
    }
}
