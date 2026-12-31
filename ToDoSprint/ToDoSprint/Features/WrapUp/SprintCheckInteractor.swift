import Foundation

/// S-03a Sprint check. SC TSD 8. Streams emit the current value on subscription, then on every relevant
/// change, equal consecutive values dropped. No edit, delete, bulk or create method (AC-37).
@MainActor
protocol SprintCheckInteractor {
    /// The undecided tasks of the sprint that starts `sprintStart`; `.ended` and finishes once that sprint
    /// is no longer current or the check period no longer applies.
    func sprintCheckUpdates(for sprintStart: CalendarDay) -> AsyncStream<SprintCheckUpdate>
    /// Done, carry or send back for one task; one save, then `recordDataChange()`; no toast (AC-36).
    /// Throws `SprintCheckError`, `TaskActionError`, `PersistenceError`.
    func applyChoice(_ choice: SprintCheckChoice, to taskID: TaskID, for sprintStart: CalendarDay) async throws
}
