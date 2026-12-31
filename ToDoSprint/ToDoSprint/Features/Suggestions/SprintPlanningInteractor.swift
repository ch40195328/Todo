import Foundation

/// S-03b Sprint planning. PL TSD 7. No bulk accept (AC-24), no create (AC-30), no leave method (AC-8,
/// AC-47). Undo goes through `TransientBarsInteractor.undo(_:)` on the overlay.
@MainActor
protocol SprintPlanningInteractor {
    /// The current value on subscription, then on every task, bucket, schedule or day change; finishes
    /// after `.ended`.
    func planningUpdates(for mode: PlanningEntry) -> AsyncStream<PlanningUpdate>
    /// Add: into `window.slot`, accepted mark, `recordDataChange()`, then the "Added to …" toast.
    /// Throws `PlanningError`, `TaskActionError`, `PersistenceError`.
    func acceptSuggestion(_ taskID: TaskID, for target: PlanningTarget) async throws
    /// Skip: skipped mark only, `recordDataChange()`, then the "Skipped …" toast.
    /// Throws `PlanningError`, `TaskActionError`, `PersistenceError`.
    func skipSuggestion(_ taskID: TaskID, for target: PlanningTarget) async throws
}
