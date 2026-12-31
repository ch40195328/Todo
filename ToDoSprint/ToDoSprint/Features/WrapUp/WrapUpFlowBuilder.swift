import SwiftUI

/// Builds the S-03 container from its feature protocol (PATTERNS 7, SC TSD 8.1). `stepBuilder` comes
/// from App and builds S-03a or S-03b; `dismissSheet` clears My Sprint's sheet item.
@MainActor
struct WrapUpFlowBuilder {
    private let interactor: any WrapUpFlowInteractor
    private let launch: WrapUpLaunch
    private let stepBuilder: @MainActor (WrapUpStep, WrapUpFlowActions) -> WrapUpHostedStep
    private let dismissSheet: @MainActor () -> Void

    init(
        interactor: any WrapUpFlowInteractor,
        launch: WrapUpLaunch,
        stepBuilder: @escaping @MainActor (WrapUpStep, WrapUpFlowActions) -> WrapUpHostedStep,
        dismissSheet: @escaping @MainActor () -> Void
    ) {
        self.interactor = interactor
        self.launch = launch
        self.stepBuilder = stepBuilder
        self.dismissSheet = dismissSheet
    }

    func build() -> WrapUpFlowView {
        WrapUpFlowView(
            viewModel: WrapUpFlowViewModel(interactor: interactor, launch: launch),
            stepBuilder: stepBuilder,
            dismissSheet: dismissSheet
        )
    }
}
