import Foundation

/// Root route, launch and day changes. TSD SP 7 / BT 7 `AppLaunchInteractor`, iteration 1 subset
/// (the wrap-up card and the day-evaluation issue members come later).
@MainActor
protocol AppLaunchInteractor {
    /// Seeds the Inbox once (BT AC-17, AC-31), then the day evaluation. Throws
    /// `PersistenceError.loadFailed` when the store cannot be opened; nothing is written then (SP AC-66).
    /// "Try Again" calls it again.
    func prepareForLaunch() async throws
    /// `.onboarding` while no schedule exists (SP AC-1, AC-4), `.main` once one does.
    func appRouteUpdates() -> AsyncStream<AppRoute>
    /// The scene became active: re-reads the day (SP AC-54).
    func appDidBecomeActive() async
    /// Follows `dayUpdates()`; runs until cancelled (SP AC-55).
    func observeDayChanges() async
}
