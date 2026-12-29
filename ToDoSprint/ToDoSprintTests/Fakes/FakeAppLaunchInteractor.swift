import Foundation
@testable import ToDoSprint

/// Fake root feature protocol (iteration 0 subset). Records the call order and lets the test push routes.
@MainActor
final class FakeAppLaunchInteractor: AppLaunchInteractor {
    enum Call: Equatable {
        case prepareForLaunch
        case appRouteUpdates
    }

    private var continuations: [AsyncStream<AppRoute>.Continuation] = []
    private var current: AppRoute?
    private var heldPrepare: CheckedContinuation<Void, Never>?

    private(set) var calls: [Call] = []
    /// When true, `prepareForLaunch` suspends until `releasePrepareForLaunch()`.
    var holdsPrepareForLaunch = false

    init(route: AppRoute?) {
        self.current = route
    }

    func send(_ route: AppRoute) {
        current = route
        for continuation in continuations { continuation.yield(route) }
    }

    func releasePrepareForLaunch() {
        heldPrepare?.resume()
        heldPrepare = nil
    }

    func prepareForLaunch() async throws {
        calls.append(.prepareForLaunch)
        if holdsPrepareForLaunch {
            await withCheckedContinuation { continuation in
                heldPrepare = continuation
            }
        }
    }

    func appRouteUpdates() -> AsyncStream<AppRoute> {
        calls.append(.appRouteUpdates)
        let (stream, continuation) = AsyncStream<AppRoute>.makeStream()
        continuations.append(continuation)
        if let current { continuation.yield(current) }
        return stream
    }

    /// Iteration 1 stub conformance: no-ops, not recorded.
    func appDidBecomeActive() async {}

    func observeDayChanges() async {}
}
