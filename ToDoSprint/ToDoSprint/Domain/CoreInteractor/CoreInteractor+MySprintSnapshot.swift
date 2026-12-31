import Foundation

/// Assembles `MySprintSnapshot` (SP TSD 5.1 `+MySprintSnapshot`). Pure apart from the Policies it
/// calls, so `mySprintUpdates()` can run it inside its stream transform. Track 2.
extension CoreInteractor {
    /// Places every task with `SprintPlacementPolicy` against `schedule.currentSprint`, splits with
    /// `SprintBoardPolicy`, sums with `SprintEffortPolicy`, and sets `hasPullCandidates` from
    /// `PullCandidatePolicy`. Tasks whose bucket is missing are left out (BT TSD 3).
    nonisolated static func makeMySprintSnapshot(
        schedule: SprintSchedule,
        tasks: [Task],
        buckets: [Bucket],
        today: CalendarDay
    ) -> MySprintSnapshot {
        fatalError("Iteration 2 stub")
    }
}
