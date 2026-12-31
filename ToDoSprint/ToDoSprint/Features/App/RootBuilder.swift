import SwiftUI

/// Builds the root from its feature protocol; the destinations come in as closures built by the
/// composition root (PATTERNS 7, TSD SP 7; iteration 0 review B1). The tab shell shows `mySprint`
/// and `myBuckets` as its two tabs (APP-FLOW 1.1).
///
/// The closures run inside `RootView.body`, so they may run on every body evaluation: they must only
/// build Views and never do real work. SwiftUI keeps the first ViewModel in `@State` and discards
/// the extra ones.
@MainActor
struct RootBuilder {
    private let interactor: any AppLaunchInteractor
    private let onboarding: @MainActor () -> AnyView
    private let mySprint: @MainActor () -> AnyView
    private let myBuckets: @MainActor () -> AnyView
    private let transientBars: @MainActor () -> AnyView

    /// `transientBars`: the app-level overlay (undo toasts, the sprint offer), above the tab shell.
    init(
        interactor: any AppLaunchInteractor,
        onboarding: @escaping @MainActor () -> AnyView,
        mySprint: @escaping @MainActor () -> AnyView,
        myBuckets: @escaping @MainActor () -> AnyView,
        transientBars: @escaping @MainActor () -> AnyView
    ) {
        self.interactor = interactor
        self.onboarding = onboarding
        self.mySprint = mySprint
        self.myBuckets = myBuckets
        self.transientBars = transientBars
    }

    func build() -> RootView {
        RootView(
            viewModel: RootViewModel(interactor: interactor),
            onboarding: onboarding,
            mySprint: mySprint,
            myBuckets: myBuckets,
            transientBars: transientBars
        )
    }
}
