import Foundation
@testable import ToDoSprint

/// Fake S-01 feature protocol. The test pushes snapshots and decides how `startFirstSprint` ends.
@MainActor
final class FakeOnboardingInteractor: OnboardingInteractor {
    private var continuations: [AsyncStream<OnboardingSnapshot>.Continuation] = []
    private var current: OnboardingSnapshot?
    private var heldStart: CheckedContinuation<Void, Never>?

    private(set) var startFirstSprintCalls: [SprintLength] = []
    var startFirstSprintResult: Result<Sprint, PersistenceError>
    /// When true, `startFirstSprint` suspends until `releaseStartFirstSprint()`.
    var holdsStartFirstSprint = false

    init(snapshot: OnboardingSnapshot?, startFirstSprintResult: Result<Sprint, PersistenceError>) {
        self.current = snapshot
        self.startFirstSprintResult = startFirstSprintResult
    }

    func send(_ snapshot: OnboardingSnapshot) {
        current = snapshot
        for continuation in continuations { continuation.yield(snapshot) }
    }

    func releaseStartFirstSprint() {
        heldStart?.resume()
        heldStart = nil
    }

    func onboardingUpdates() -> AsyncStream<OnboardingSnapshot> {
        let (stream, continuation) = AsyncStream<OnboardingSnapshot>.makeStream()
        continuations.append(continuation)
        if let current { continuation.yield(current) }
        return stream
    }

    func startFirstSprint(length: SprintLength) async throws -> Sprint {
        startFirstSprintCalls.append(length)
        if holdsStartFirstSprint {
            await withCheckedContinuation { continuation in
                heldStart = continuation
            }
        }
        return try startFirstSprintResult.get()
    }
}
