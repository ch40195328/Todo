import Foundation

/// "Add to this sprint?" after a save (D-4 A; BT AC-39, AC-40, AC-44, AC-45; BT TSD 5.3, 6.6). Track 1.
extension CoreInteractor {
    /// `TransientBarsInteractor` requirement. BT TSD 5.3 "Accept the offer": peek (gone:
    /// `UndoError.noLongerAvailable`), then the Track 2 pull into `.thisSprint` and removal of the offered
    /// day from `ignoredSprintOfferDays`, in one `taskManager.update`; dismiss; `recordDataChange()` if written.
    func acceptSprintOffer(_ barID: TransientBarID) async throws {
        fatalError("Iteration 2 stub")
    }

    /// Shows O-2 with the window from `TransientBarTimingPolicy`. The offered day was already added to
    /// `ignoredSprintOfferDays` in the save that raised it (BT TSD 6.6).
    func showSprintOffer(taskID: TaskID, deadlineDay: CalendarDay, context: SprintOfferContext) async {
        fatalError("Iteration 2 stub")
    }
}
