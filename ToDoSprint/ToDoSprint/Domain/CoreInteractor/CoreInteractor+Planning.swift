import Foundation

/// S-03b Sprint planning (PL TSD 5.4). Shared helpers are in `+PlanningSupport`. Track B.
extension CoreInteractor: SprintPlanningInteractor {
    /// PL TSD 5.4 "Snapshot stream": the target is fixed from the first usable combination; `.ended` and
    /// finish when the window for `mode` is nil or has another target.
    func planningUpdates(for mode: PlanningEntry) -> AsyncStream<PlanningUpdate> {
        let catalog = Self.mergeLatest(bucketManager.bucketUpdates(), taskManager.taskUpdates())
        let calendar = Self.mergeLatest(sprintManager.scheduleUpdates(), dayManager.dayUpdates())
        return Self.planningStream(mode: mode, source: Self.mergeLatest(catalog, calendar))
    }

    /// PL TSD 5.4 "Accept": `currentSchedule()`, window guard (`.planningEnded`), suggestion guard
    /// (`.noLongerSuggested`), `SprintMembershipPolicy.pull`, `markAccepted`, one `taskManager.update`,
    /// `recordDataChange()`, then `showUndo(.acceptedSuggestion(...))`.
    func acceptSuggestion(_ taskID: TaskID, for target: PlanningTarget) async throws {
        let (task, window, schedule) = try await suggestionForCommand(taskID, target: target)
        let placement = SprintPlacementPolicy.placement(of: task, currentSprint: schedule.currentSprint)
        let pulled: Task
        switch SprintMembershipPolicy.pull(task: task, placement: placement, slot: window.slot, schedule: schedule) {
        case .success(.updated(let updated)): pulled = updated
        case .success(.unchanged): throw PlanningError.noLongerSuggested
        case .failure(let error): throw error
        }
        let accepted = PlanningDecisionPolicy.markAccepted(
            pulled,
            plannedSprintStart: window.plannedSprint.start,
            currentSprintStart: schedule.currentSprint.start
        )
        try await taskManager.update(accepted)
        await recordDataChange()
        await showUndo(.acceptedSuggestion(
            taskID: task.id,
            title: task.title,
            plannedSprintStart: window.plannedSprint.start,
            slot: window.slot
        ))
    }

    /// PL TSD 5.4 "Skip": the same guards, `markSkipped`, one `taskManager.update`, `recordDataChange()`,
    /// then `showUndo(.skippedSuggestion(...))`.
    func skipSuggestion(_ taskID: TaskID, for target: PlanningTarget) async throws {
        let (task, window, schedule) = try await suggestionForCommand(taskID, target: target)
        let skipped = PlanningDecisionPolicy.markSkipped(
            task,
            plannedSprintStart: window.plannedSprint.start,
            currentSprintStart: schedule.currentSprint.start
        )
        try await taskManager.update(skipped)
        await recordDataChange()
        await showUndo(.skippedSuggestion(taskID: task.id, title: task.title, plannedSprintStart: window.plannedSprint.start))
    }

    // MARK: - Private

    /// PL TSD 5.4 Accept steps 1 to 3, shared by Skip: the day is evaluated first (`currentSchedule()`),
    /// the window must still have `target`, and the task must still be a suggestion, read fresh.
    private func suggestionForCommand(
        _ taskID: TaskID,
        target: PlanningTarget
    ) async throws -> (Task, PlanningWindow, SprintSchedule) {
        let schedule = try await currentSchedule()
        guard let window = Self.planningWindow(for: target.mode, schedule: schedule, today: dayManager.today()),
              window.target == target else { throw PlanningError.planningEnded }
        guard let task = try await taskManager.task(taskID) else { throw TaskActionError.taskNotFound }
        let bucketIDs = Set(try await bucketManager.buckets().map(\.id))
        guard PlanningSuggestionPolicy.isSuggested(task, window: window, bucketIDs: bucketIDs) else {
            throw PlanningError.noLongerSuggested
        }
        return (task, window, schedule)
    }

    /// Steps 2 to 5 of the snapshot stream. Runs off the main actor; finishes after `.ended`.
    /// Equal consecutive snapshots are dropped.
    private nonisolated static func planningStream(
        mode: PlanningEntry,
        source: AsyncStream<(([Bucket], [Task]), (SprintSchedule?, CalendarDay))>
    ) -> AsyncStream<PlanningUpdate> {
        let (stream, continuation) = AsyncStream<PlanningUpdate>.makeStream()
        let reader = _Concurrency.Task {
            var target: PlanningTarget?
            var last: PlanningSnapshot?
            for await ((buckets, tasks), (storedSchedule, today)) in source {
                guard let schedule = evaluatedSchedule(storedSchedule, today: today) else { continue }
                let fixed = target ?? planningWindow(for: mode, schedule: schedule, today: today)?.target
                guard let fixed, let snapshot = planningSnapshot(
                    target: fixed, tasks: tasks, buckets: buckets, schedule: schedule, today: today
                ) else {
                    continuation.yield(.ended)
                    break
                }
                target = fixed
                guard snapshot != last else { continue }
                last = snapshot
                continuation.yield(.snapshot(snapshot))
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in reader.cancel() }
        return stream
    }
}
