import Foundation
import Synchronization

/// The in-memory day-evaluation issue of `DefaultDayManager` (SP TSD 4.2, EX TSD 4): the current value
/// for each new subscriber, then each change; equal consecutive values dropped. One continuation per
/// stream call, removed on termination. Never persisted.
final class EvaluationIssueStore: Sendable {
    private struct State {
        var issue: DayEvaluationIssue?
        var subscribers = StreamSubscribers<DayEvaluationIssue?>()
    }

    private let state = Mutex(State())

    func set(_ issue: DayEvaluationIssue?) {
        state.withLock { state in
            state.issue = issue
            state.subscribers.send(issue)
        }
    }

    func updates() -> AsyncStream<DayEvaluationIssue?> {
        let (stream, continuation) = AsyncStream<DayEvaluationIssue?>.makeStream()
        let id = UUID()
        state.withLock { state in
            state.subscribers.add(id, continuation, current: state.issue)
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.subscribers.remove(id) }
        }
        return stream
    }
}
