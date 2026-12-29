import SwiftUI

/// Builds the root from the feature protocols and composes the child builders (PATTERNS 7, TSD SP 7).
/// The App passes the one `CoreInteractor` as each protocol.
@MainActor
struct RootBuilder {
    private let interactor: any AppLaunchInteractor
    private let onboardingBuilder: OnboardingBuilder
    private let mySprintBuilder: MySprintBuilder

    init(
        interactor: any AppLaunchInteractor,
        onboardingInteractor: any OnboardingInteractor,
        mySprintInteractor: any MySprintInteractor
    ) {
        self.interactor = interactor
        self.onboardingBuilder = OnboardingBuilder(interactor: onboardingInteractor)
        self.mySprintBuilder = MySprintBuilder(interactor: mySprintInteractor)
    }

    func build() -> RootView {
        let onboardingBuilder = onboardingBuilder
        let mySprintBuilder = mySprintBuilder
        return RootView(
            viewModel: RootViewModel(interactor: interactor),
            onboarding: { AnyView(onboardingBuilder.build()) },
            mySprint: { AnyView(mySprintBuilder.build()) }
        )
    }
}
