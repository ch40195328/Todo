import Foundation

/// S-03b Sprint planning (PL TSD 5.4). Shared helpers are in `+PlanningSupport`. Track B.
extension CoreInteractor: SprintPlanningInteractor {
    /// PL TSD 5.4 "Snapshot stream": the target is fixed from the first usable combination; `.ended` and
    /// finish when the window for `mode` is nil or has another target.
    func planningUpdates(for mode: PlanningEntry) -> AsyncStream<PlanningUpdate> {
        fatalError("Iteration 4 stub")
    }

    /// PL TSD 5.4 "Accept": `currentSchedule()`, window guard (`.planningEnded`), suggestion guard
    /// (`.noLongerSuggested`), `SprintMembershipPolicy.pull`, `markAccepted`, one `taskManager.update`,
    /// `recordDataChange()`, then `showUndo(.acceptedSuggestion(...))`.
    func acceptSuggestion(_ taskID: TaskID, for target: PlanningTarget) async throws {
        fatalError("Iteration 4 stub")
    }

    /// PL TSD 5.4 "Skip": the same guards, `markSkipped`, one `taskManager.update`, `recordDataChange()`,
    /// then `showUndo(.skippedSuggestion(...))`.
    func skipSuggestion(_ taskID: TaskID, for target: PlanningTarget) async throws {
        fatalError("Iteration 4 stub")
    }
}
