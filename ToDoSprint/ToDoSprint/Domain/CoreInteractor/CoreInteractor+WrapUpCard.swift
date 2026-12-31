import Foundation
import os

private let wrapUpCardLogger = Logger(subsystem: "TodoSprint", category: "WrapUpCard")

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
        let placed = placedTasks(tasks, buckets: buckets, currentSprint: schedule.currentSprint)
        let unfinishedCount = SprintCheckPolicy.undecided(placed).count
        let suggestionCount = nextSprintSuggestions(tasks: tasks, buckets: buckets, schedule: schedule, today: today).count
        return WrapUpCardPolicy.evaluate(
            currentSprint: schedule.currentSprint,
            today: today,
            memory: memory,
            unfinishedCount: unfinishedCount,
            suggestionCount: suggestionCount
        )
    }

    /// Every task with its `SprintPlacementPolicy` placement and bucket name; tasks whose bucket is
    /// missing are left out (BT TSD 3).
    nonisolated static func placedTasks(_ tasks: [Task], buckets: [Bucket], currentSprint: Sprint) -> [PlacedTask] {
        let bucketNames = Dictionary(buckets.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        return tasks.compactMap { task in
            guard let bucketName = bucketNames[task.bucketID] else { return nil }
            let placement = SprintPlacementPolicy.placement(of: task, currentSprint: currentSprint)
            return PlacedTask(task: task, placement: placement, bucketName: bucketName)
        }
    }

    /// `setWrapUpCardMemory(WrapUpCardMemory(sprintStart:, isCompact: true))`: a plain set, so a user
    /// dismissal always wins over the recorder. Throws `PersistenceError`.
    func markWrapUpCardCompact(sprintStart: CalendarDay) async throws {
        try await sprintManager.setWrapUpCardMemory(WrapUpCardMemory(sprintStart: sprintStart, isCompact: true))
    }

    /// SC TSD 6.4 step 3: when `evaluation.memoryToRecord` is non-nil and differs from `memory`,
    /// `replaceWrapUpCardMemory(expected: memory, with:)`; a lost compare-and-set is ignored (the memory
    /// stream re-emits). Failures are logged. Never writes a task, never calls `recordDataChange()`.
    func recordWrapUpCardIfNeeded(_ evaluation: WrapUpCardEvaluation, stored memory: WrapUpCardMemory?) async {
        guard let record = evaluation.memoryToRecord, record != memory else { return }
        do {
            let written = try await sprintManager.replaceWrapUpCardMemory(expected: memory, with: record)
            if !written {
                wrapUpCardLogger.info("The card memory changed meanwhile; the recorder evaluates again.")
            }
        } catch {
            wrapUpCardLogger.error("Recording the card failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
