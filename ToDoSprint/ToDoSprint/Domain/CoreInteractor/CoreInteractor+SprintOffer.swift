import Foundation

/// "Add to this sprint?" after a save (D-4 A; BT AC-39, AC-40, AC-44, AC-45; BT TSD 5.3, 6.6). Track 1.
extension CoreInteractor {
    /// `TransientBarsInteractor` requirement. BT TSD 5.3 "Accept the offer": peek (gone:
    /// `UndoError.noLongerAvailable`), then the Track 2 pull into `.thisSprint` and removal of the offered
    /// day from `ignoredSprintOfferDays`, in one `taskManager.update`; dismiss; `recordDataChange()` if written.
    /// No sprint, a task gone, already in a sprint or done since: no write, the bar ends silently.
    /// A `PersistenceError` leaves the bar, so "Try Again" can call this again.
    func acceptSprintOffer(_ barID: TransientBarID) async throws {
        guard let bar = await transientBarManager.bar(barID),
              case .sprintOffer(let taskID, let deadlineDay, _) = bar.kind
        else { throw UndoError.noLongerAvailable }
        try await ensureDayEvaluated()
        guard let schedule = try await sprintManager.schedule(),
              let task = try await taskManager.task(taskID)
        else {
            await endBars([barID])
            return
        }
        let placement = SprintPlacementPolicy.placement(of: task, currentSprint: schedule.currentSprint)
        let outcome = SprintMembershipPolicy.pull(task: task, placement: placement, slot: .thisSprint, schedule: schedule)
        guard case .success(.updated(var pulled)) = outcome else {
            await endBars([barID])
            return
        }
        // Accepted, not ignored: the day leaves the offer memory in the same write (BT TSD 6.6).
        pulled.ignoredSprintOfferDays.remove(deadlineDay)
        try await taskManager.update([pulled])
        await endBars([barID])
        await recordDataChange()
    }

    /// Shows O-2 with the window from `TransientBarTimingPolicy`. The offered day was already added to
    /// `ignoredSprintOfferDays` in the save that raised it (BT TSD 6.6).
    func showSprintOffer(taskID: TaskID, deadlineDay: CalendarDay, context: SprintOfferContext) async {
        await showTransientBar(.sprintOffer(taskID: taskID, deadlineDay: deadlineDay, context: context))
    }

    // MARK: - After a save in the task editor (BT TSD 5.3 "Create task" step 6, "Update task" step 4)

    /// `SprintOfferPolicy` for `task` as it will be saved: placed against the current sprint, with its
    /// previous deadline (nil for a new task) and its offer memory. Throws `PersistenceError`.
    func sprintOfferDecision(
        for task: Task,
        previousDeadline: Deadline?,
        origin: TaskEditorOrigin?
    ) async throws -> SprintOfferDecision {
        let currentSprint = try await sprintManager.schedule()?.currentSprint
        return SprintOfferPolicy.decide(
            previousDeadline: previousDeadline,
            newDeadline: task.deadline,
            placement: SprintPlacementPolicy.placement(of: task, currentSprint: currentSprint),
            origin: origin,
            currentSprint: currentSprint,
            today: dayManager.today(),
            ignoredDays: task.ignoredSprintOfferDays
        )
    }

    /// The offered day goes into `ignoredSprintOfferDays` in the same write that raises the offer, so an
    /// ignored offer is never repeated for that day (AC-44) and survives the app being killed (BT TSD 6.6).
    nonisolated static func recordingOffer(_ decision: SprintOfferDecision, in task: Task) -> Task {
        guard case .offer(let day) = decision else { return task }
        var recorded = task
        recorded.ignoredSprintOfferDays.insert(day)
        return recorded
    }

    /// Shows O-2 after the save's `recordDataChange()` when the decision offers.
    func raiseSprintOffer(_ decision: SprintOfferDecision, for taskID: TaskID) async {
        guard case .offer(let day) = decision else { return }
        await showSprintOffer(taskID: taskID, deadlineDay: day, context: .taskEditor)
    }
}
