import SwiftUI

/// Builds S-03b as a hosted step of the S-03 container (PATTERNS 7, PL TSD 7). `onFlowClosed` is a
/// no-op: closing planning skips nothing (AC-8, AC-47).
@MainActor
struct SprintPlanningBuilder {
    private let interactor: any SprintPlanningInteractor
    private let mode: PlanningEntry
    private let pickerBuilder: @MainActor (SprintSlot, @escaping @MainActor (Int) -> Void) -> AnyView
    private let closeFlow: @MainActor () -> Void

    /// `pickerBuilder`: the S-04 planning variant for a slot and its `onAdded`. `closeFlow`:
    /// `WrapUpFlowActions.closeFlow`.
    init(
        interactor: any SprintPlanningInteractor,
        mode: PlanningEntry,
        pickerBuilder: @escaping @MainActor (SprintSlot, @escaping @MainActor (Int) -> Void) -> AnyView,
        closeFlow: @escaping @MainActor () -> Void
    ) {
        self.interactor = interactor
        self.mode = mode
        self.pickerBuilder = pickerBuilder
        self.closeFlow = closeFlow
    }

    func makeHostedStep() -> WrapUpHostedStep {
        WrapUpHostedStep(
            view: AnyView(PlanningView(
                viewModel: PlanningViewModel(interactor: interactor, mode: mode, closeFlow: closeFlow),
                pickerBuilder: pickerBuilder,
                closeFlow: closeFlow
            )),
            onFlowClosed: {}
        )
    }
}
