import Foundation

/// The card's user intent from My Sprint (SC TSD 6.6 "Not now") and the card recorder of the root
/// (SC TSD 6.4). Members of `MySprintInteractor` and `AppLaunchInteractor`. Track A.
extension CoreInteractor {
    /// "Not now": `currentSchedule()`; another sprint or no card -> return; else
    /// `markWrapUpCardCompact(sprintStart:)`. Throws `PersistenceError` (O-5 in My Sprint, the card stays
    /// full). Not a data change.
    func dismissWrapUpCard(for sprintStart: CalendarDay) async throws {
        fatalError("Iteration 4 stub")
    }

    /// The card recorder (SC TSD 6.4), run by `RootViewModel.start()` with `observeDayChanges()`: merges
    /// tasks, buckets, schedule, card memory and day with gating, then `recordWrapUpCardIfNeeded`.
    /// Runs until cancelled.
    func observeWrapUpCard() async {
        fatalError("Iteration 4 stub")
    }
}
