import Foundation

/// Assembles `MySprintSnapshot` (SP TSD 5.1 `+MySprintSnapshot`). Pure apart from the Policies it
/// calls, so `mySprintUpdates()` can run it inside its stream transform. Track 2.
extension CoreInteractor {
    /// Places every task with `SprintPlacementPolicy` against `schedule.currentSprint`, splits with
    /// `SprintBoardPolicy`, sums with `SprintEffortPolicy`, and sets `hasPullCandidates` from
    /// `PullCandidatePolicy`. Tasks whose bucket is missing are left out (BT TSD 3; SP AC-47).
    nonisolated static func makeMySprintSnapshot(
        schedule: SprintSchedule,
        tasks: [Task],
        buckets: [Bucket],
        today: CalendarDay
    ) -> MySprintSnapshot {
        let sprint = schedule.currentSprint
        let bucketNames = Dictionary(buckets.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        let placed = tasks.compactMap { task -> PlacedTask? in
            guard let bucketName = bucketNames[task.bucketID] else { return nil }
            let placement = SprintPlacementPolicy.placement(of: task, currentSprint: sprint)
            return PlacedTask(task: task, placement: placement, bucketName: bucketName)
        }
        let sections = SprintBoardPolicy.split(placed)
        let candidates = PullCandidatePolicy.candidates(tasks: tasks, buckets: buckets, schedule: schedule)
        return MySprintSnapshot(
            today: today,
            sprint: sprint,
            position: SprintWindowPolicy.position(of: sprint, today: today),
            nextSprint: SprintWindowPolicy.sprint(start: sprint.nextSprintStart, length: schedule.nextLength),
            thisSprintTasks: sections.thisSprint,
            nextSprintTasks: sections.nextSprint,
            doneTasks: sections.done,
            effort: SprintEffortPolicy.summary(
                thisSprint: sections.thisSprint.map(\.task),
                done: sections.done.map(\.task)
            ),
            nextSprintEffort: SprintEffortPolicy.total(of: sections.nextSprint.map(\.task)),
            hasPullCandidates: candidates.emptyReason == nil
        )
    }
}
