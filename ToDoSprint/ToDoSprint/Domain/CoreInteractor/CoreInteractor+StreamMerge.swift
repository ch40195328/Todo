import Foundation

/// Stream helpers for CoreInteractor's snapshot streams (TSD SP 5.1 `+StreamMerge`, iteration 0 subset).
extension AsyncStream where Element: Sendable {
    /// Maps each element; nil results are skipped and equal consecutive results are dropped.
    /// Cancelling the returned stream cancels the reading of `self`.
    func compactMapDistinct<Output: Equatable & Sendable>(
        _ transform: @escaping @Sendable (Element) -> Output?
    ) -> AsyncStream<Output> {
        let source = self
        let (stream, continuation) = AsyncStream<Output>.makeStream()
        let reader = _Concurrency.Task {
            var last: Output?
            for await element in source {
                guard let output = transform(element), output != last else { continue }
                last = output
                continuation.yield(output)
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in reader.cancel() }
        return stream
    }
}
