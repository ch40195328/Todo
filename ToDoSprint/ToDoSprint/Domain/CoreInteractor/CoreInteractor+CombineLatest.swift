import Foundation
import Synchronization

/// Latest-value combination of two streams for CoreInteractor's snapshot streams (SP TSD 5.1
/// `+StreamMerge`). Emits once both streams have produced a value, then on every value of either.
/// Cancelling the returned stream cancels the reading of both sources; it finishes when both finish.
func combineLatest<First: Sendable, Second: Sendable>(
    _ first: AsyncStream<First>,
    _ second: AsyncStream<Second>
) -> AsyncStream<(First, Second)> {
    let (stream, continuation) = AsyncStream<(First, Second)>.makeStream()
    let latest = LatestPair<First, Second>()
    let reader = _Concurrency.Task {
        await withTaskGroup(of: Void.self) { group in
            group.addTask {
                for await value in first {
                    if let pair = latest.setFirst(value) { continuation.yield(pair) }
                }
            }
            group.addTask {
                for await value in second {
                    if let pair = latest.setSecond(value) { continuation.yield(pair) }
                }
            }
        }
        continuation.finish()
    }
    continuation.onTermination = { _ in reader.cancel() }
    return stream
}

/// The latest value of each source, guarded so both readers can update it.
private final class LatestPair<First: Sendable, Second: Sendable>: Sendable {
    private let values = Mutex<(first: First?, second: Second?)>((nil, nil))

    func setFirst(_ value: First) -> (First, Second)? {
        values.withLock { values in
            values.first = value
            return values.second.map { (value, $0) }
        }
    }

    func setSecond(_ value: Second) -> (First, Second)? {
        values.withLock { values in
            values.second = value
            return values.first.map { ($0, value) }
        }
    }
}
