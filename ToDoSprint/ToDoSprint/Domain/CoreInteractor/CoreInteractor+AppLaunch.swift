import Foundation

extension CoreInteractor: AppLaunchInteractor {
    /// Opens the store and seeds the Inbox once, never again (BT 5.6, AC-17, AC-31). The seed is the
    /// first store access; if the store cannot be opened (or the seed cannot be written) this throws
    /// `PersistenceError.loadFailed`, nothing is written, and "Try Again" calls it again (SP AC-66).
    /// Then the day evaluation (SP TSD 5.3), which never throws: its failure shows as the issue alert
    /// when it included an expiry, never as the launch alert.
    func prepareForLaunch() async throws {
        do {
            let inbox = Bucket(id: BucketID(rawValue: UUID()), name: Bucket.inboxName, createdAt: dayManager.now())
            _ = try await bucketManager.seedInboxIfNeeded(inbox)
            _ = try await sprintManager.schedule()
        } catch {
            throw PersistenceError.loadFailed
        }
        await evaluateDay()
    }

    func appRouteUpdates() -> AsyncStream<AppRoute> {
        sprintManager.scheduleUpdates().compactMapDistinct { schedule in
            schedule == nil ? AppRoute.onboarding : AppRoute.main
        }
    }

    /// The scene became active: the day is re-read and emitted if it changed (SP AC-54).
    func appDidBecomeActive() async {
        await dayManager.appDidBecomeActive()
    }

    /// Follows the day until cancelled (SP TSD 5.3): each emitted day runs `evaluateDay()`, one after
    /// another (launch, foreground on a later day, midnight, clock and time zone changes; AC-42, AC-54,
    /// AC-55). Snapshot streams merge `dayUpdates()` themselves, so headers update with no write.
    func observeDayChanges() async {
        for await _ in dayManager.dayUpdates() {
            await evaluateDay()
        }
    }

    /// EX 3.11: `dayManager.evaluationIssueUpdates()`.
    func dayEvaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?> {
        dayManager.evaluationIssueUpdates()
    }

    /// `evaluateDay()`; never throws, not a data change (SP TSD 5.2). The shown issue is cleared first, so
    /// a retry that fails again raises the alert again (one alert per failed evaluation, EX TSD 8.6).
    func retryDayEvaluation() async {
        await dayManager.setEvaluationIssue(nil)
        await evaluateDay()
    }

    /// `dayManager.setEvaluationIssue(nil)`; not a data change.
    func dismissDayEvaluationIssue() async {
        await dayManager.setEvaluationIssue(nil)
    }
}
