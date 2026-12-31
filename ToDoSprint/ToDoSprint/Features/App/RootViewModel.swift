import Foundation
import Observation

/// Decides what the app shows: launching, onboarding, the main tabs or the launch alert.
/// TSD SP 8.1.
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

    /// SP TSD 8.1, EX TSD 8.6 (O-5 evaluation variant): "Couldn't save" / "Some tasks couldn't be updated
    /// for today. Try again.", "Try Again" and "OK", above any sheet. Set from
    /// `dayEvaluationIssueUpdates()` (followed by `start()`). Track A.
    private(set) var issueAlert: SaveErrorAlert? = nil

    private let interactor: any AppLaunchInteractor

    init(interactor: any AppLaunchInteractor) {
        self.interactor = interactor
    }

    /// Called from the View's `.task` (SP TSD 5.3): prepares the launch, then follows
    /// `appRouteUpdates()` and `observeDayChanges()` together until cancelled.
    /// A failed preparation sets `.loadFailed` and the launch alert; nothing else runs.
    func start() async {
        do {
            try await interactor.prepareForLaunch()
        } catch {
            route = .loadFailed
            launchAlert = .cannotOpen
            return
        }
        async let routes: Void = followRoutes()
        async let days: Void = observeDays()
        _ = await (routes, days)
    }

    /// "Try Again" on the launch alert: clears the alert and runs `start()` again (SP AC-66).
    /// On another failure the same alert shows again.
    func retryLaunch() async {
        guard route == .loadFailed else { return }
        launchAlert = nil
        route = .launching
        await start()
    }

    /// `scenePhase == .active`: forwards to `appDidBecomeActive()` (SP AC-54).
    func sceneBecameActive() async {
        await interactor.appDidBecomeActive()
    }

    /// Issue alert "Try Again": `retryDayEvaluation()`. Track A.
    func retryDayEvaluation() async {
        fatalError("Iteration 3 stub")
    }

    /// Issue alert "OK": `dismissDayEvaluationIssue()`. Track A.
    func dismissDayEvaluationIssue() async {
        fatalError("Iteration 3 stub")
    }

    private func observeDays() async {
        await interactor.observeDayChanges()
    }

    private func followRoutes() async {
        for await appRoute in interactor.appRouteUpdates() {
            let next: Route = appRoute == .onboarding ? .onboarding : .main
            if route != next {
                route = next
            }
        }
    }
}
