import Foundation

/// The S-03 container. SC TSD 8.
@MainActor
protocol WrapUpFlowInteractor {
    /// `.open`, then `.ended` once the sprint that starts `sprintStart` is no longer current; finishes
    /// after `.ended`.
    func wrapUpFlowUpdates(for sprintStart: CalendarDay) -> AsyncStream<WrapUpFlowStatus>
    /// The user closed the sheet: marks the card compact if one exists; never throws; not a data change.
    func closeWrapUpFlow(for sprintStart: CalendarDay) async
}
