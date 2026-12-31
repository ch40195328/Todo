import Foundation

/// Root route, launch and day changes. TSD SP 7 / BT 7 `AppLaunchInteractor`.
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
    /// Follows `dayUpdates()` and runs `evaluateDay()` for each day; runs until cancelled (SP AC-55).
    func observeDayChanges() async
    /// SC TSD 6.4: the card recorder; runs until cancelled. Records the card whichever tab is shown.
    func observeWrapUpCard() async
    /// EX 3.11 (EX AC-52): the current issue, then on change; nil when there is none.
    func dayEvaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?>
    /// "Try Again" on the issue alert: never throws; runs `evaluateDay()`. Not a data change.
    func retryDayEvaluation() async
    /// "OK" on the issue alert: sets the issue to nil; the next trigger retries. Not a data change.
    func dismissDayEvaluationIssue() async
}
