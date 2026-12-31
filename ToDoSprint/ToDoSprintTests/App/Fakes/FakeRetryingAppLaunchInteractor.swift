import Foundation
@testable import ToDoSprint

/// Fake root feature protocol for the iteration 1 launch alert and day handling (SP TSD 8.1, 5.3).
/// `prepareForLaunch` throws `PersistenceError.loadFailed` while `failuresRemaining > 0`.
/// `observeDayChanges` runs until its task is cancelled, as the protocol says, so a root that awaited it
/// before following routes would never route. (Track 1; the iteration 0 `FakeAppLaunchInteractor` stays.)
@MainActor
final class FakeRetryingAppLaunchInteractor: AppLaunchInteractor {
    enum Call: Equatable {
        case prepareForLaunch
        case appRouteUpdates
        case appDidBecomeActive
        case observeDayChanges
    }

    private var continuations: [AsyncStream<AppRoute>.Continuation] = []
    private var current: AppRoute

    private(set) var calls: [Call] = []
    var failuresRemaining: Int

    init(route: AppRoute, failuresRemaining: Int) {
        self.current = route
        self.failuresRemaining = failuresRemaining
    }

    func count(_ call: Call) -> Int {
        calls.filter { $0 == call }.count
    }

    func send(_ route: AppRoute) {
        current = route
        for continuation in continuations { continuation.yield(route) }
    }

    func prepareForLaunch() async throws {
        calls.append(.prepareForLaunch)
        if failuresRemaining > 0 {
            failuresRemaining -= 1
            throw PersistenceError.loadFailed
        }
    }

    func appRouteUpdates() -> AsyncStream<AppRoute> {
        calls.append(.appRouteUpdates)
        let (stream, continuation) = AsyncStream<AppRoute>.makeStream()
        continuations.append(continuation)
        continuation.yield(current)
        return stream
    }

    func appDidBecomeActive() async {
        calls.append(.appDidBecomeActive)
    }

    func observeDayChanges() async {
        calls.append(.observeDayChanges)
        let (never, _) = AsyncStream<Void>.makeStream()
        for await _ in never {}
    }
}
