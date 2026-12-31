import SwiftUI

/// S-03a shell. Three equal borderless text buttons per row (SC UX 2.3); "Close" and "Next: plan next
/// sprint" bound to `actions`. Track A builds the body.
struct SprintCheckView: View {
    @State private var viewModel: SprintCheckViewModel
    private let actions: WrapUpFlowActions

    init(viewModel: SprintCheckViewModel, actions: WrapUpFlowActions) {
        _viewModel = State(initialValue: viewModel)
        self.actions = actions
    }

    var body: some View {
        // Iteration 4 stub.
        EmptyView()
    }
}
