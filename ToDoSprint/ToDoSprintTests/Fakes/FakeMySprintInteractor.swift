import Foundation
@testable import ToDoSprint

/// Fake S-02 feature protocol (iteration 0 subset). The test pushes snapshots.
@MainActor
final class FakeMySprintInteractor: MySprintInteractor {
    private var continuations: [AsyncStream<MySprintSnapshot>.Continuation] = []
    private var current: MySprintSnapshot?

    init(snapshot: MySprintSnapshot?) {
        self.current = snapshot
    }

    func send(_ snapshot: MySprintSnapshot) {
        current = snapshot
        for continuation in continuations { continuation.yield(snapshot) }
    }

    func mySprintUpdates() -> AsyncStream<MySprintSnapshot> {
        let (stream, continuation) = AsyncStream<MySprintSnapshot>.makeStream()
        continuations.append(continuation)
        if let current { continuation.yield(current) }
        return stream
    }

    // Iteration 2 stub compile fix: the task commands do nothing.
    func markDone(_ taskID: TaskID) async throws {}
    func markNotDone(_ taskID: TaskID) async throws {}
    func sendBackToBucket(_ taskID: TaskID) async throws {}
    func deleteTask(_ taskID: TaskID) async throws {}
}
