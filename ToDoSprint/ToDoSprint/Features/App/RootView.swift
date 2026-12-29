import SwiftUI

/// Chooses between launch background, S-01 and S-02 from `RootViewModel.route`.
/// The App builds the feature views (each with its own ViewModel) and passes them in, so this View
/// and its ViewModel know only the route (PATTERNS 7). No tab bar in iteration 0.
struct RootView: View {
    let viewModel: RootViewModel
    private let onboarding: OnboardingView?
    private let mySprint: MySprintView?

    init(viewModel: RootViewModel, onboarding: OnboardingView? = nil, mySprint: MySprintView? = nil) {
        self.viewModel = viewModel
        self.onboarding = onboarding
        self.mySprint = mySprint
    }

    var body: some View {
        ZStack {
            switch viewModel.route {
            case .launching:
                launchBackground
            case .onboarding:
                if let onboarding { onboarding.transition(.opacity) } else { launchBackground }
            case .main:
                if let mySprint { mySprint.transition(.opacity) } else { launchBackground }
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
