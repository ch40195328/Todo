import Foundation
@testable import ToDoSprint

/// Fake root feature protocol (iteration 0 subset). Records the call order and lets the test push routes.
/// Iteration 3 (Track A): the test pushes day-evaluation issues; "Try Again" and "OK" are counted
/// (kept out of `calls`, whose exact value older tests check).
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

    // MARK: Day-evaluation issue (iteration 3)

    private var issueContinuations: [AsyncStream<DayEvaluationIssue?>.Continuation] = []
    private var currentIssue: DayEvaluationIssue?
    private(set) var retryDayEvaluationCount = 0
    private(set) var dismissDayEvaluationIssueCount = 0
    private(set) var issueSubscriptionCount = 0

    func sendIssue(_ issue: DayEvaluationIssue?) {
        currentIssue = issue
        for continuation in issueContinuations { continuation.yield(issue) }
    }

    /// The current issue, then each pushed one; never finishes on its own.
    func dayEvaluationIssueUpdates() -> AsyncStream<DayEvaluationIssue?> {
        issueSubscriptionCount += 1
        let (stream, continuation) = AsyncStream<DayEvaluationIssue?>.makeStream()
        issueContinuations.append(continuation)
        continuation.yield(currentIssue)
        return stream
    }

    func retryDayEvaluation() async {
        retryDayEvaluationCount += 1
    }

    func dismissDayEvaluationIssue() async {
        dismissDayEvaluationIssueCount += 1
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

    // MARK: Card recorder (iteration 4, Track A)

    /// `observeWrapUpCard()` calls; kept out of `calls`, whose exact value older tests check.
    private(set) var observeWrapUpCardCount = 0

    /// Counted, then returns at once (the real recorder runs until cancelled).
    func observeWrapUpCard() async {
        observeWrapUpCardCount += 1
    }
}
