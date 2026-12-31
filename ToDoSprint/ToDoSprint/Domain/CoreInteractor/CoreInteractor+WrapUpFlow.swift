import Foundation
import os

private let wrapUpFlowLogger = Logger(subsystem: "TodoSprint", category: "WrapUpFlow")

/// The S-03 container (SC TSD 6.6). Track A.
extension CoreInteractor: WrapUpFlowInteractor {
    /// Merges schedule and day with gating: `.open`, then `.ended` and finish once
    /// `currentSprint.start != sprintStart` (APP-FLOW S-03, 4.5 step 7).
    func wrapUpFlowUpdates(for sprintStart: CalendarDay) -> AsyncStream<WrapUpFlowStatus> {
        Self.mergeLatest(sprintManager.scheduleUpdates(), dayManager.dayUpdates())
            .compactMapDistinct { schedule, today -> WrapUpFlowStatus? in
                guard let schedule = CoreInteractor.evaluatedSchedule(schedule, today: today) else { return nil }
                return schedule.currentSprint.start == sprintStart ? .open : .ended
            }
            .finishing { $0 == .ended }
    }

    /// Reads the stored schedule (no evaluation); if it is still that sprint, the day is in the check
    /// period and a card exists, `markWrapUpCardCompact(sprintStart:)`. Before the check day (including a
    /// clock set back) and on days 1 and 2 nothing is written (SC TSD 6.6 step 4, decision of
    /// 2026-12-28). Never throws; failures are logged; not a data change (AC-13, AC-48).
    func closeWrapUpFlow(for sprintStart: CalendarDay) async {
        do {
            let today = dayManager.today()
            guard let schedule = Self.evaluatedSchedule(try await sprintManager.schedule(), today: today),
                  schedule.currentSprint.start == sprintStart,
                  NinetyPercentPolicy.isInCheckPeriod(schedule.currentSprint, today: today) else { return }
            let evaluation = Self.wrapUpCardEvaluation(
                tasks: try await taskManager.tasks(),
                buckets: try await bucketManager.buckets(),
                schedule: schedule,
                memory: try await sprintManager.wrapUpCardMemory(),
                today: today
            )
            guard evaluation.card != nil else { return }
            try await markWrapUpCardCompact(sprintStart: sprintStart)
        } catch {
            wrapUpFlowLogger.error("Recording the closed flow failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
