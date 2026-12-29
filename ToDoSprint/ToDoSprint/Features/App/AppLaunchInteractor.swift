import Foundation

/// Root route. Iteration 0 subset of TSD SP 7 `AppLaunchInteractor`.
@MainActor
protocol AppLaunchInteractor {
    /// Throws `PersistenceError.loadFailed` when the store cannot be opened (the alert comes later).
    func prepareForLaunch() async throws
    /// `.onboarding` while no schedule exists (SP AC-1, AC-4), `.main` once one does.
    func appRouteUpdates() -> AsyncStream<AppRoute>
}
