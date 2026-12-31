import Foundation

/// Stream helpers for every CoreInteractor snapshot stream (SP TSD 5.1 `+StreamMerge`).
/// Internal to the module; only CoreInteractor extensions use them.
extension CoreInteractor {
    /// The latest value of each source, emitted once both have produced a value, then on every value of
    /// either. Serialized: both sources feed one event stream read by one consumer loop, so the last
    /// emitted pair always holds the latest value of each source. Finishes when both sources finish;
    /// cancelling the returned stream cancels the reading of both sources.
    nonisolated static func mergeLatest<First: Sendable, Second: Sendable>(
        _ first: AsyncStream<First>,
        _ second: AsyncStream<Second>
    ) -> AsyncStream<(First, Second)> {
        let (output, continuation) = AsyncStream<(First, Second)>.makeStream()
        let (events, sink) = AsyncStream<MergeEvent<First, Second>>.makeStream()
        let pump = _Concurrency.Task {
            await withTaskGroup(of: Void.self) { group in
                group.addTask { for await value in first { sink.yield(.first(value)) } }
                group.addTask { for await value in second { sink.yield(.second(value)) } }
            }
            sink.finish()
        }
        let consumer = _Concurrency.Task {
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
        continuation.onTermination = { _ in
            consumer.cancel()
            pump.cancel()
        }
        return output
    }
}

extension AsyncStream where Element: Sendable {
    /// Maps each element in order with a sync or async transform. A nil result is skipped and an
    /// output equal to the last emitted one is dropped. Streams that must emit nil (for example
    /// "the bucket is gone") use an optional `Output` and return `.some(nil)`.
    /// Cancelling the returned stream cancels the reading of `self`.
    func compactMapDistinct<Output: Equatable & Sendable>(
        _ transform: @escaping @Sendable (Element) async -> Output?
    ) -> AsyncStream<Output> {
        let source = self
        let (stream, continuation) = AsyncStream<Output>.makeStream()
        let reader = _Concurrency.Task {
            var last: Output?
            for await element in source {
                guard let output = await transform(element) else { continue }
                if let last, last == output { continue }
                last = output
                continuation.yield(output)
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in reader.cancel() }
        return stream
    }
}

/// One value from either source of `mergeLatest`.
private enum MergeEvent<First: Sendable, Second: Sendable>: Sendable {
    case first(First)
    case second(Second)
}
