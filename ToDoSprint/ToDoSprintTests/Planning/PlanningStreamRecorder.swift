import Foundation
@testable import ToDoSprint

/// Records a planning stream on the main actor, and whether it finished (PL TSD 7: "finishes after .ended").
@MainActor
final class PlanningStreamRecorder {
    private(set) var values: [PlanningUpdate] = []
    private(set) var finished = false
    private var task: _Concurrency.Task<Void, Never>?

    init(_ stream: AsyncStream<PlanningUpdate>) {
        task = _Concurrency.Task { [weak self] in
            for await value in stream {
                self?.values.append(value)
            }
            self?.finished = true
        }
    }

    var snapshots: [PlanningSnapshot] { values.compactMap(\.snapshot) }
    var lastSnapshot: PlanningSnapshot? { snapshots.last }
    var sawEnded: Bool { values.contains(.ended) }

    /// Waits until a snapshot satisfies `condition` and returns it (nil after the timeout).
    func waitForSnapshot(timeout: Duration = .seconds(2), where condition: (PlanningSnapshot) -> Bool = { _ in true }) async -> PlanningSnapshot? {
        _ = await waitUntil(timeout: timeout) { self.snapshots.contains(where: condition) }
        return snapshots.last(where: condition)
    }

    /// Waits until `.ended` arrived and the stream finished.
    func waitForEndedAndFinished(timeout: Duration = .seconds(2)) async -> Bool {
        await waitUntil(timeout: timeout) { self.sawEnded && self.finished }
    }

    func cancel() {
        task?.cancel()
        task = nil
    }
}
