import Foundation

extension CoreInteractor: AppLaunchInteractor {
    /// Iteration 0: only verifies that the store opens (throws `PersistenceError.loadFailed`).
    /// The Inbox seed and the day evaluation join here in later iterations.
    func prepareForLaunch() async throws {
        do {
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

    func appDidBecomeActive() async {
        fatalError("Iteration 1 stub")
    }

    func observeDayChanges() async {
        fatalError("Iteration 1 stub")
    }
}
