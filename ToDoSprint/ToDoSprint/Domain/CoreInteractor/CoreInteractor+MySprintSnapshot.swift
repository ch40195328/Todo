import Foundation

/// Assembles `MySprintSnapshot` (SP TSD 5.1 `+MySprintSnapshot`). Pure apart from the Policies it
/// calls, so `mySprintUpdates()` can run it inside its stream transform. Track 2.
extension CoreInteractor {
    /// Places every task with `SprintPlacementPolicy` against `schedule.currentSprint`, splits with
    /// `SprintBoardPolicy`, sums with `SprintEffortPolicy`, and sets `hasPullCandidates` from
    /// `PullCandidatePolicy`. Tasks whose bucket is missing are left out (BT TSD 3; SP AC-47).
    /// `planningEntry` from `PlanningEntryPolicy` (SP AC-60); `wrapUpCard` from
    /// `wrapUpCardEvaluation(...).card` with the stored card `memory` (SC TSD 6.3; SP AC-51, AC-58, AC-59).
    /// Snapshot gating (SP TSD 5.4): sprint snapshots are built only from a schedule evaluated for
    /// today (`evaluatedThrough >= today`). Other combinations (the day has turned and the evaluation has
    /// not written yet) are skipped; the evaluation's write emits the right one. A clock set back passes,
    /// because `evaluatedThrough` never moves back (AC-42, AC-67). Used by My Sprint and the picker.
    nonisolated static func evaluatedSchedule(_ schedule: SprintSchedule?, today: CalendarDay) -> SprintSchedule? {
        guard let schedule, schedule.evaluatedThrough >= today else { return nil }
        return schedule
    }

    nonisolated static func makeMySprintSnapshot(
        schedule: SprintSchedule,
        tasks: [Task],
        buckets: [Bucket],
        memory: WrapUpCardMemory?,
        today: CalendarDay
    ) -> MySprintSnapshot {
        let sprint = schedule.currentSprint
        let placed = placedTasks(tasks, buckets: buckets, currentSprint: sprint)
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
            hasPullCandidates: candidates.emptyReason == nil,
            planningEntry: PlanningEntryPolicy.entry(schedule: schedule, today: today),
            wrapUpCard: wrapUpCardEvaluation(
                tasks: tasks,
                buckets: buckets,
                schedule: schedule,
                memory: memory,
                today: today
            ).card
        )
    }
}
