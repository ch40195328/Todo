import Foundation

/// The card's user intent from My Sprint (SC TSD 6.6 "Not now") and the card recorder of the root
/// (SC TSD 6.4). Members of `MySprintInteractor` and `AppLaunchInteractor`. Track A.
extension CoreInteractor {
    /// "Not now": `currentSchedule()`; another sprint or no card -> return; else
    /// `markWrapUpCardCompact(sprintStart:)`. Throws `PersistenceError` (O-5 in My Sprint, the card stays
    /// full). Not a data change: never calls `recordDataChange()` (SC AC-48).
    func dismissWrapUpCard(for sprintStart: CalendarDay) async throws {
        let schedule = try await currentSchedule()
        guard schedule.currentSprint.start == sprintStart else { return }
        let evaluation = Self.wrapUpCardEvaluation(
            tasks: try await taskManager.tasks(),
            buckets: try await bucketManager.buckets(),
            schedule: schedule,
            memory: try await sprintManager.wrapUpCardMemory(),
            today: dayManager.today()
        )
        guard evaluation.card != nil else { return }
        try await markWrapUpCardCompact(sprintStart: sprintStart)
    }

    /// The card recorder (SC TSD 6.4), run by `RootViewModel.start()` with `observeDayChanges()`: merges
    /// tasks, buckets, schedule, card memory and day with gating, then `recordWrapUpCardIfNeeded`, one
    /// combination after another. Records the card whichever tab is shown. Writes card memory only, by
    /// compare-and-set, so a user's "Not now" or Close (plain sets) always wins. Runs until cancelled.
    func observeWrapUpCard() async {
        for await inputs in wrapUpInputs(includesCardMemory: true) {
            let evaluation = Self.wrapUpCardEvaluation(
                tasks: inputs.tasks,
                buckets: inputs.buckets,
                schedule: inputs.schedule,
                memory: inputs.memory,
                today: inputs.today
            )
            await recordWrapUpCardIfNeeded(evaluation, stored: inputs.memory)
        }
    }
}
