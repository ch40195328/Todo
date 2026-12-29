import SwiftUI

/// Chooses between launch background, S-01 and S-02 from `RootViewModel.route`.
/// The destinations come in as builder closures (PATTERNS 7), so this View and its ViewModel
/// know only the route, never the Sprint feature types. No tab bar in iteration 0.
struct RootView: View {
    @State private var viewModel: RootViewModel
    private let onboarding: @MainActor () -> AnyView
    private let mySprint: @MainActor () -> AnyView

    init(
        viewModel: RootViewModel,
        onboarding: @escaping @MainActor () -> AnyView,
        mySprint: @escaping @MainActor () -> AnyView
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onboarding = onboarding
        self.mySprint = mySprint
    }

    var body: some View {
        ZStack {
            switch viewModel.route {
            case .launching, .loadFailed:
                launchBackground
            case .onboarding:
                onboarding().transition(.opacity)
            case .main:
                mySprint().transition(.opacity)
            }
        }
        .animation(.default, value: viewModel.route)
        .task { await viewModel.start() }
    }

    private var launchBackground: some View {
        Rectangle()
            .fill(.background)
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }
}
