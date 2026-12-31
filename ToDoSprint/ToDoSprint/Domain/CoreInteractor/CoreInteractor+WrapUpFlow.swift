import Foundation

/// The S-03 container (SC TSD 6.6). Track A.
extension CoreInteractor: WrapUpFlowInteractor {
    /// Merges schedule and day with gating: `.open`, then `.ended` and finish once
    /// `currentSprint.start != sprintStart`.
    func wrapUpFlowUpdates(for sprintStart: CalendarDay) -> AsyncStream<WrapUpFlowStatus> {
        fatalError("Iteration 4 stub")
    }

    /// Reads the stored schedule (no evaluation); if it is still that sprint and a card exists,
    /// `markWrapUpCardCompact(sprintStart:)`. Never throws; failures are logged; not a data change.
    func closeWrapUpFlow(for sprintStart: CalendarDay) async {
        fatalError("Iteration 4 stub")
    }
}
