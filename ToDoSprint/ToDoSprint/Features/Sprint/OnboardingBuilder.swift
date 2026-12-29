import SwiftUI

/// Builds S-01 from its feature protocol only (PATTERNS 7, TSD SP 7).
@MainActor
struct OnboardingBuilder {
    private let interactor: any OnboardingInteractor

    init(interactor: any OnboardingInteractor) {
        self.interactor = interactor
    }

    func build() -> OnboardingView {
        OnboardingView(viewModel: OnboardingViewModel(interactor: interactor))
    }
}
