import SwiftUI

/// The app-level overlay: glass toasts stacked above the tab bar (up to three, "2 more") and the
/// offer bar above them. It stays across tab switches, pushes and sheets (APP-FLOW O-1).
/// Iteration 2 stub: an empty shell that does not start `viewModel.load()`; Track 1 builds it.
struct TransientBarsView: View {
    @State private var viewModel: TransientBarsViewModel

    init(viewModel: TransientBarsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
    }
}
