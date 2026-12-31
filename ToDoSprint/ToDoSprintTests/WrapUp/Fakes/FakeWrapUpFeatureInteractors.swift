import Foundation
@testable import ToDoSprint

/// Fake S-03a feature protocol (SC TSD 8). The test pushes updates and decides how each `applyChoice`
/// ends: success, a thrown error, or held until released (to observe the in-flight state).
@MainActor
final class FakeSprintCheckInteractor: SprintCheckInteractor {
    struct ChoiceCall: Equatable {
        let choice: SprintCheckChoice
        let taskID: TaskID
        let sprintStart: CalendarDay
    }

    private var continuations: [AsyncStream<SprintCheckUpdate>.Continuation] = []
    private var current: SprintCheckUpdate?
    private var held: [CheckedContinuation<Void, Never>] = []

    private(set) var subscriptions: [CalendarDay] = []
    private(set) var choiceCalls: [ChoiceCall] = []
    /// Thrown by the next `applyChoice` calls, in order; nil entries succeed. Empty: success.
    var nextErrors: [(any Error)?] = []
    /// When true, `applyChoice` suspends until `releaseHeldChoices()`.
    var holdsChoices = false

    init(update: SprintCheckUpdate? = nil) {
        current = update
    }

    func send(_ update: SprintCheckUpdate) {
        current = update
        for continuation in continuations { continuation.yield(update) }
    }

    /// Sends `.ended` and finishes the stream, as the real one does.
    func end() {
        send(.ended)
        for continuation in continuations { continuation.finish() }
    }

    func releaseHeldChoices() {
        let waiting = held
        held = []
        for continuation in waiting { continuation.resume() }
    }

    var heldChoiceCount: Int { held.count }

    func sprintCheckUpdates(for sprintStart: CalendarDay) -> AsyncStream<SprintCheckUpdate> {
        subscriptions.append(sprintStart)
        let (stream, continuation) = AsyncStream<SprintCheckUpdate>.makeStream()
        continuations.append(continuation)
        if let current { continuation.yield(current) }
        return stream
    }

    func applyChoice(_ choice: SprintCheckChoice, to taskID: TaskID, for sprintStart: CalendarDay) async throws {
        choiceCalls.append(ChoiceCall(choice: choice, taskID: taskID, sprintStart: sprintStart))
        let error = nextErrors.isEmpty ? nil : nextErrors.removeFirst()
        if holdsChoices {
            await withCheckedContinuation { continuation in held.append(continuation) }
        }
        if let error { throw error }
    }
}

/// Fake S-03 container protocol (SC TSD 8). The test pushes the status; closes are recorded.
@MainActor
final class FakeWrapUpFlowInteractor: WrapUpFlowInteractor {
    private var continuations: [AsyncStream<WrapUpFlowStatus>.Continuation] = []

    private(set) var subscriptions: [CalendarDay] = []
    private(set) var closeCalls: [CalendarDay] = []

    init() {}

    func send(_ status: WrapUpFlowStatus) {
        for continuation in continuations { continuation.yield(status) }
    }

    /// Sends `.ended` and finishes, as the real stream does at sprint end.
    func end() {
        send(.ended)
        for continuation in continuations { continuation.finish() }
    }

    func wrapUpFlowUpdates(for sprintStart: CalendarDay) -> AsyncStream<WrapUpFlowStatus> {
        subscriptions.append(sprintStart)
        let (stream, continuation) = AsyncStream<WrapUpFlowStatus>.makeStream()
        continuations.append(continuation)
        continuation.yield(.open)
        return stream
    }

    func closeWrapUpFlow(for sprintStart: CalendarDay) async {
        closeCalls.append(sprintStart)
    }
}
