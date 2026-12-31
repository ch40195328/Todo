import Foundation

/// S-03a Sprint check (SC TSD 6.5, 6.7). Track A.
extension CoreInteractor: SprintCheckInteractor {
    /// Merges tasks, buckets, schedule and day with snapshot gating; `.ended` and finish once
    /// `currentSprint.start != sprintStart` or the check period no longer applies; otherwise the undecided
    /// tasks ordered by `TaskOrderingPolicy.deadlineOrderFirmFirst`.
    func sprintCheckUpdates(for sprintStart: CalendarDay) -> AsyncStream<SprintCheckUpdate> {
        fatalError("Iteration 4 stub")
    }

    /// SC TSD 6.5: `currentSchedule()`, the period and sprint guard (`.checkNotAvailable`), the
    /// undecided guard (`.noLongerUndecided`), one `taskManager.update`, then `recordDataChange()`.
    func applyChoice(_ choice: SprintCheckChoice, to taskID: TaskID, for sprintStart: CalendarDay) async throws {
        fatalError("Iteration 4 stub")
    }
}
