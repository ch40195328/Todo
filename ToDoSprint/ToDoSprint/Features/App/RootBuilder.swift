import SwiftUI

/// Builds the root from its feature protocol; the destinations come in as closures built by the
/// composition root (PATTERNS 7, TSD SP 7; iteration 0 review B1). Iteration 1 (Track 1): the tab
/// shell shows `mySprint` and `myBuckets` as its two tabs.
@MainActor
struct RootBuilder {
    private let interactor: any AppLaunchInteractor
    private let onboarding: @MainActor () -> AnyView
    private let mySprint: @MainActor () -> AnyView
    private let myBuckets: @MainActor () -> AnyView

    init(
        interactor: any AppLaunchInteractor,
        onboarding: @escaping @MainActor () -> AnyView,
        mySprint: @escaping @MainActor () -> AnyView,
        myBuckets: @escaping @MainActor () -> AnyView
    ) {
        self.interactor = interactor
        self.onboarding = onboarding
        self.mySprint = mySprint
        self.myBuckets = myBuckets
    }

    func build() -> RootView {
        RootView(
            viewModel: RootViewModel(interactor: interactor),
            onboarding: onboarding,
            mySprint: mySprint
        )
    }
}
