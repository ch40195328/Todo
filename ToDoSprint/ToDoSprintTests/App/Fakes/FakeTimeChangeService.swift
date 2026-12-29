import Foundation
import Synchronization
@testable import ToDoSprint

/// `TimeChangeService` whose events the test sends by hand. One continuation per `timeChanges()` call,
/// removed on termination (SP TSD 4.1).
final class FakeTimeChangeService: TimeChangeService {
    private let continuations = Mutex<[UUID: AsyncStream<TimeChange>.Continuation]>([:])

    init() {}

    /// The number of live `timeChanges()` streams.
    var subscriberCount: Int { continuations.withLock { $0.count } }

    func send(_ change: TimeChange) {
        let targets = continuations.withLock { Array($0.values) }
        for continuation in targets { continuation.yield(change) }
    }

    func timeChanges() -> AsyncStream<TimeChange> {
        let (stream, continuation) = AsyncStream<TimeChange>.makeStream()
        let id = UUID()
        continuations.withLock { $0[id] = continuation }
        continuation.onTermination = { [weak self] _ in
            self?.continuations.withLock { $0[id] = nil }
        }
        return stream
    }
}
