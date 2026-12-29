import Foundation
import Observation

/// Decides what the app shows: launching, onboarding or the main screen. TSD SP 8.1 (iteration 0 subset).
@MainActor
@Observable
final class RootViewModel {
    enum Route: Equatable {
        case launching
        case onboarding
        case main
    }

    private(set) var route: Route = .launching

    private let interactor: any AppLaunchInteractor

    init(interactor: any AppLaunchInteractor) {
        self.interactor = interactor
    }

    /// Called from the View's `.task`: prepares the launch, then follows `appRouteUpdates()`.
    func start() async {
        fatalError("Iteration 0 stub")
    }
}
