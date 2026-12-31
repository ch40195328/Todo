import Foundation

/// Shared card helpers (SC TSD 6.1 `+WrapUpCard`, 6.3). Used by `+MySprint`, `+WrapUpFlow`, the card
/// intents and the recorder, so they all agree on the same inputs. Track A.
extension CoreInteractor {
    /// SC TSD 6.3: placements against `schedule.currentSprint` -> `SprintCheckPolicy.undecided(...).count`,
    /// `nextSprintSuggestions(tasks:buckets:schedule:today:).count` (Track B) -> `WrapUpCardPolicy.evaluate`.
    nonisolated static func wrapUpCardEvaluation(
        tasks: [Task],
        buckets: [Bucket],
        schedule: SprintSchedule,
        memory: WrapUpCardMemory?,
        today: CalendarDay
    ) -> WrapUpCardEvaluation {
        fatalError("Iteration 4 stub")
    }

    /// `setWrapUpCardMemory(WrapUpCardMemory(sprintStart:, isCompact: true))`: a plain set, so a user
    /// dismissal always wins over the recorder. Throws `PersistenceError`.
    func markWrapUpCardCompact(sprintStart: CalendarDay) async throws {
        fatalError("Iteration 4 stub")
    }

    /// SC TSD 6.4 step 3: when `evaluation.memoryToRecord` is non-nil and differs from `memory`,
    /// `replaceWrapUpCardMemory(expected: memory, with:)`; a lost compare-and-set is ignored (the memory
    /// stream re-emits). Failures are logged. Never writes a task, never calls `recordDataChange()`.
    func recordWrapUpCardIfNeeded(_ evaluation: WrapUpCardEvaluation, stored memory: WrapUpCardMemory?) async {
        fatalError("Iteration 4 stub")
    }
}
