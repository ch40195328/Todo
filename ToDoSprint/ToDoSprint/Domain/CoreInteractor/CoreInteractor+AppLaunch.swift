import Foundation

extension CoreInteractor: AppLaunchInteractor {
    /// Opens the store and seeds the Inbox once, never again (BT 5.6, AC-17, AC-31). The seed is the
    /// first store access; if the store cannot be opened (or the seed cannot be written) this throws
    /// `PersistenceError.loadFailed`, nothing is written, and "Try Again" calls it again (SP AC-66).
    /// No day evaluation yet: there are no tasks in sprints in iteration 1.
    func prepareForLaunch() async throws {
        do {
            let inbox = Bucket(id: BucketID(rawValue: UUID()), name: Bucket.inboxName, createdAt: dayManager.now())
            _ = try await bucketManager.seedInboxIfNeeded(inbox)
            _ = try await sprintManager.schedule()
        } catch {
            throw PersistenceError.loadFailed
        }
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

    /// Follows the day until cancelled (SP TSD 5.3). Snapshot streams merge `dayUpdates()` themselves,
    /// so headers and rows update with no write; the day evaluation joins here with rollover.
    func observeDayChanges() async {
        for await _ in dayManager.dayUpdates() {}
    }

    /// EX 3.11: `dayManager.evaluationIssueUpdates()`. Track A.
    func dayEvaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?> {
        fatalError("Iteration 3 stub")
    }

    /// `evaluateDay()`; never throws, not a data change (SP TSD 5.2). Track A.
    func retryDayEvaluation() async {
        fatalError("Iteration 3 stub")
    }

    /// `dayManager.setEvaluationIssue(nil)`; not a data change. Track A.
    func dismissDayEvaluationIssue() async {
        fatalError("Iteration 3 stub")
    }
}
