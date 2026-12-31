import Foundation
@testable import ToDoSprint

/// `SprintPlanningInteractor` for `PlanningViewModelTests`. The test drives the stream (`send`, `finish`),
/// records every call, can make a call throw, and can hold a call open (`holdCalls`) so the in-flight
/// guard can be observed. Conforms to the feature protocol only.
@MainActor
final class FakeSprintPlanningInteractor: SprintPlanningInteractor {
    enum Call: Equatable {
        case accept(TaskID, PlanningTarget)
        case skip(TaskID, PlanningTarget)
    }

    private(set) var subscribedModes: [PlanningEntry] = []
    private(set) var calls: [Call] = []
    /// Thrown by the next accept or skip calls until set back to nil.
    var acceptError: (any Error)?
    var skipError: (any Error)?
    /// While true, accept and skip wait until `releaseHeldCalls()`.
    var holdCalls = false

    private var continuations: [AsyncStream<PlanningUpdate>.Continuation] = []
    private var held: [CheckedContinuation<Void, Never>] = []

    var heldCallCount: Int { held.count }

    // MARK: Test controls

    func send(_ update: PlanningUpdate) {
        for continuation in continuations { continuation.yield(update) }
    }

    func finish() {
        for continuation in continuations { continuation.finish() }
    }

    func releaseHeldCalls() {
        let pending = held
        held = []
        holdCalls = false
        for continuation in pending { continuation.resume() }
    }

    // MARK: SprintPlanningInteractor

    func planningUpdates(for mode: PlanningEntry) -> AsyncStream<PlanningUpdate> {
        subscribedModes.append(mode)
        let (stream, continuation) = AsyncStream<PlanningUpdate>.makeStream()
        continuations.append(continuation)
        return stream
    }

    func acceptSuggestion(_ taskID: TaskID, for target: PlanningTarget) async throws {
        calls.append(.accept(taskID, target))
        await waitIfHeld()
        if let acceptError { throw acceptError }
    }

    func skipSuggestion(_ taskID: TaskID, for target: PlanningTarget) async throws {
        calls.append(.skip(taskID, target))
        await waitIfHeld()
        if let skipError { throw skipError }
    }

    private func waitIfHeld() async {
        guard holdCalls else { return }
        await withCheckedContinuation { continuation in held.append(continuation) }
    }
}
