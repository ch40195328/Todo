import Foundation
import Observation

/// Decides what the app shows: launching, onboarding, the main tabs or the launch alert.
/// TSD SP 8.1, iteration 1 subset (no day-evaluation issue alert yet).
@MainActor
@Observable
final class RootViewModel {
    enum Route: Equatable {
        case launching
        case onboarding
        case main
        /// The store cannot be opened (SP AC-66); the plain launch background shows behind the alert.
        case loadFailed
    }

    private(set) var route: Route = .launching

    /// Non-nil exactly in `.loadFailed`.
    private(set) var launchAlert: LaunchAlertDisplay? = nil

    private let interactor: any AppLaunchInteractor

    init(interactor: any AppLaunchInteractor) {
        self.interactor = interactor
    }

    /// Called from the View's `.task`: prepares the launch, then follows `appRouteUpdates()`.
    /// Iteration 1 (Track 1): a `loadFailed` sets `.loadFailed` and `launchAlert`; day changes are observed.
    func start() async {
        do {
            try await interactor.prepareForLaunch()
        } catch {
            return
        }
        for await appRoute in interactor.appRouteUpdates() {
            let next: Route = appRoute == .onboarding ? .onboarding : .main
            if route != next {
                route = next
            }
        }
    }

    /// "Try Again" on the launch alert: runs `start()` again.
    func retryLaunch() async {
        fatalError("Iteration 1 stub")
    }

    /// `scenePhase == .active`: forwards to `appDidBecomeActive()`.
    func sceneBecameActive() async {
        fatalError("Iteration 1 stub")
    }
}
