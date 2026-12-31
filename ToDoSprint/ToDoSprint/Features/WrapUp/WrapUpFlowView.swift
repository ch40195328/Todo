import SwiftUI

/// S-03 container: one sheet, one NavigationStack, root `viewModel.rootStep`, pushed steps from
/// `viewModel.path`. Steps come from `stepBuilder` (built by App); each step draws its own "Close" bound
/// to `WrapUpFlowActions.closeFlow`. Swipe down is caught by `.onDisappear`. SC TSD 8.1, 9.2. Track A.
struct WrapUpFlowView: View {
    @State private var viewModel: WrapUpFlowViewModel
    private let stepBuilder: @MainActor (WrapUpStep, WrapUpFlowActions) -> WrapUpHostedStep
    private let dismissSheet: @MainActor () -> Void

    init(
        viewModel: WrapUpFlowViewModel,
        stepBuilder: @escaping @MainActor (WrapUpStep, WrapUpFlowActions) -> WrapUpHostedStep,
        dismissSheet: @escaping @MainActor () -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.stepBuilder = stepBuilder
        self.dismissSheet = dismissSheet
    }

    var body: some View {
        NavigationStack(path: $viewModel.path) {
            hostedStep(viewModel.rootStep)
                .navigationDestination(for: WrapUpStep.self) { step in
                    hostedStep(step)
                }
        }
        .task { await viewModel.start() }
        .onChange(of: viewModel.path) { old, new in
            old.filter { !new.contains($0) }.forEach(viewModel.unregister)
        }
        .onChange(of: viewModel.shouldDismiss) { _, shouldDismiss in
            if shouldDismiss { dismissSheet() }
        }
        .onDisappear {
            let viewModel = viewModel
            _Concurrency.Task { await viewModel.sheetDidDisappear() }
        }
    }

    private func hostedStep(_ step: WrapUpStep) -> WrapUpHostedStepView {
        let viewModel = viewModel
        let actions = WrapUpFlowActions(
            closeFlow: { _Concurrency.Task { await viewModel.closeTapped() } },
            pushPlanningNextSprint: { viewModel.push(.planning(.planNextSprint)) }
        )
        return WrapUpHostedStepView(
            build: { stepBuilder(step, actions) },
            register: { onFlowClosed in viewModel.register(step, onFlowClosed: onFlowClosed) }
        )
    }
}

/// Builds its hosted step once, caches it in `@State` and registers its `onFlowClosed`.
struct WrapUpHostedStepView: View {
    let build: @MainActor () -> WrapUpHostedStep
    let register: @MainActor (@escaping @MainActor () -> Void) -> Void

    @State private var hosted: AnyView?

    var body: some View {
        Group {
            if let hosted {
                hosted
            } else {
                Color.clear
            }
        }
        .onAppear {
            guard hosted == nil else { return }
            let step = build()
            hosted = step.view
            register(step.onFlowClosed)
        }
    }
}
