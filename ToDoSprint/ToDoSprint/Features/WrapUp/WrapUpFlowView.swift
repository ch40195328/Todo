import SwiftUI

/// S-03 container shell: one sheet, one NavigationStack, root `viewModel.rootStep`, pushed steps from
/// `viewModel.path`. Steps come from `stepBuilder` (built by App). Track A builds the body.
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
        // Iteration 4 stub: Track A lays out the stack, the hosted steps and the dismissal.
        NavigationStack {
            EmptyView()
        }
    }
}
