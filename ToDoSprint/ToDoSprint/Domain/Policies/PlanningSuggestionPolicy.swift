import Foundation

/// Which tasks planning suggests (PL 3.2; AC-1 to AC-4, AC-10, AC-22, AC-26, AC-31, AC-34, AC-36).
/// Pure. PL TSD 6.2.
enum PlanningSuggestionPolicy {
    /// True only when: open; not expired; no sprint membership; Firm or Soft deadline whose day is in
    /// `window` (last day included); not skipped for `window.plannedSprint.start`; bucket in `bucketIDs`.
    static func isSuggested(_ task: Task, window: PlanningWindow, bucketIDs: Set<BucketID>) -> Bool {
        guard
            task.status == .open,
            task.expiredOn == nil,
            task.sprintMembership == nil,
            let day = task.deadline.day,
            window.contains(day),
            !task.planningMemory.skipped.contains(window.plannedSprint.start),
            bucketIDs.contains(task.bucketID)
        else { return false }
        return true
    }

    /// The suggested tasks with placement `.none` and their bucket name, ordered by
    /// `TaskOrderingPolicy.deadlineOrderFirmFirst` (AC-22). No count limit.
    static func suggestions(tasks: [Task], buckets: [Bucket], window: PlanningWindow) -> [PlacedTask] {
        let names = Dictionary(buckets.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        let bucketIDs = Set(names.keys)
        let suggested = tasks.filter { isSuggested($0, window: window, bucketIDs: bucketIDs) }
        return TaskOrderingPolicy.deadlineOrderFirmFirst(suggested).compactMap { task in
            names[task.bucketID].map { PlacedTask(task: task, placement: .none, bucketName: $0) }
        }
    }

    /// Any task has `window.plannedSprint.start` in `skipped` or `accepted` ("All suggestions handled.").
    static func hasHandledSuggestions(tasks: [Task], window: PlanningWindow) -> Bool {
        let key = window.plannedSprint.start
        return tasks.contains { $0.planningMemory.skipped.contains(key) || $0.planningMemory.accepted.contains(key) }
    }

    /// Any placement other than `.completed` (PL 3.6).
    static func hasAnyTask(placed: [PlacedTask]) -> Bool {
        placed.contains { $0.placement != .completed }
    }
}
