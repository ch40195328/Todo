import Foundation

/// Which tasks planning suggests (PL 3.2; AC-1 to AC-4, AC-10, AC-22, AC-26, AC-31, AC-34, AC-36).
/// Pure. PL TSD 6.2.
enum PlanningSuggestionPolicy {
    /// True only when: open; not expired; no sprint membership; Firm or Soft deadline whose day is in
    /// `window` (last day included); not skipped for `window.plannedSprint.start`; bucket in `bucketIDs`.
    static func isSuggested(_ task: Task, window: PlanningWindow, bucketIDs: Set<BucketID>) -> Bool {
        fatalError("Iteration 4 stub")
    }

    /// The suggested tasks with placement `.none` and their bucket name, ordered by
    /// `TaskOrderingPolicy.deadlineOrderFirmFirst` (AC-22). No count limit.
    static func suggestions(tasks: [Task], buckets: [Bucket], window: PlanningWindow) -> [PlacedTask] {
        fatalError("Iteration 4 stub")
    }

    /// Any task has `window.plannedSprint.start` in `skipped` or `accepted` ("All suggestions handled.").
    static func hasHandledSuggestions(tasks: [Task], window: PlanningWindow) -> Bool {
        fatalError("Iteration 4 stub")
    }

    /// Any placement other than `.completed` (PL 3.6).
    static func hasAnyTask(placed: [PlacedTask]) -> Bool {
        fatalError("Iteration 4 stub")
    }
}
