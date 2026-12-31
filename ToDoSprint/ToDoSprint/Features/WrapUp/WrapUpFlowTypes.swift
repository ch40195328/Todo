import SwiftUI

/// What opens the S-03 container: `MySprintSheet.wrapUp(WrapUpLaunch)` (SP TSD 8.3, SC TSD 8.1).
struct WrapUpLaunch: Hashable, Identifiable, Sendable {
    let sprintStart: CalendarDay
    let rootStep: WrapUpStep

    var id: Self { self }
}

/// The container's navigation, handed to each hosted step (SC TSD 8.1).
struct WrapUpFlowActions {
    /// User close (Close, Done); the same path as swipe down.
    let closeFlow: @MainActor () -> Void
    /// S-03a "Next: plan next sprint" and "Plan next sprint".
    let pushPlanningNextSprint: @MainActor () -> Void
}

/// One step the container hosts, from its builder (SC TSD 3 item 2, 8.1; PL TSD 7).
struct WrapUpHostedStep {
    let view: AnyView
    /// Called once when the sheet closes by any means; a no-op for both V1 steps.
    let onFlowClosed: @MainActor () -> Void
}
