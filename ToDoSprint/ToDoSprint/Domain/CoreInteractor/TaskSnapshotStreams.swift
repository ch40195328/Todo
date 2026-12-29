import Foundation

/// Latest-value stream helpers for the task snapshot streams (`+BucketDetail`, `+TaskEditor`).
/// Cancelling a returned stream cancels the reading of its sources, which ends their subscriptions.
enum TaskSnapshotStreams {
    /// Emits the latest pair once both sources have emitted, then on every value from either.
    /// Finishes when both sources finish.
    static func combineLatest<First: Sendable, Second: Sendable>(
        _ first: AsyncStream<First>,
        _ second: AsyncStream<Second>
    ) -> AsyncStream<(First, Second)> {
        let (output, continuation) = AsyncStream<(First, Second)>.makeStream()
        let reader = _Concurrency.Task {
            let (events, sink) = AsyncStream<LatestEvent<First, Second>>.makeStream()
            let pump = _Concurrency.Task {
                await withTaskGroup(of: Void.self) { group in
                    group.addTask { for await value in first { sink.yield(.first(value)) } }
                    group.addTask { for await value in second { sink.yield(.second(value)) } }
                }
                sink.finish()
            }
            var latestFirst: First?
            var latestSecond: Second?
            for await event in events {
                switch event {
                case .first(let value): latestFirst = value
                case .second(let value): latestSecond = value
                }
                if let latestFirst, let latestSecond {
                    continuation.yield((latestFirst, latestSecond))
                }
            }
            pump.cancel()
            continuation.finish()
        }
        continuation.onTermination = { _ in reader.cancel() }
        return output
    }

    /// Maps each element with an async transform, in order; equal consecutive results are dropped.
    static func mapDistinct<Input: Sendable, Output: Equatable & Sendable>(
        _ source: AsyncStream<Input>,
        _ transform: @escaping @Sendable (Input) async -> Output
    ) -> AsyncStream<Output> {
        let (output, continuation) = AsyncStream<Output>.makeStream()
        let reader = _Concurrency.Task {
            var last: Output?
            for await element in source {
                let value = await transform(element)
                if let last, last == value { continue }
                last = value
                continuation.yield(value)
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in reader.cancel() }
        return output
    }
}

/// One value from either source of `combineLatest`.
private enum LatestEvent<First: Sendable, Second: Sendable>: Sendable {
    case first(First)
    case second(Second)
}
