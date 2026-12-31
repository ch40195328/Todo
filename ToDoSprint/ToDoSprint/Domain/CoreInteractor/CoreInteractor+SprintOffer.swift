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
}
