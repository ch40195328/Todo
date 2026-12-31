import Foundation

/// One gated combination of the streams the card and the check read (SC TSD 6.4, 6.7): the schedule is
/// evaluated for `today` (SP TSD 5.4 snapshot gating).
struct WrapUpStreamInputs: Sendable {
    let tasks: [Task]
    let buckets: [Bucket]
    let schedule: SprintSchedule
    let memory: WrapUpCardMemory?
    let today: CalendarDay
}

/// Stream plumbing for the card, the check and the container (SC TSD 6.4, 6.6, 6.7). Track A.
extension CoreInteractor {
    /// Merges tasks, buckets, schedule, day and (when `includesCardMemory`) the card memory with the SP
    /// merge helper; combinations with no schedule or `evaluatedThrough < today` are skipped. Without
    /// the card memory, `memory` is nil.
    func wrapUpInputs(includesCardMemory: Bool) -> AsyncStream<WrapUpStreamInputs> {
        let catalog = Self.mergeLatest(bucketManager.bucketUpdates(), taskManager.taskUpdates())
        let calendar = Self.mergeLatest(sprintManager.scheduleUpdates(), dayManager.dayUpdates())
        let memory = includesCardMemory ? sprintManager.wrapUpCardMemoryUpdates() : Self.single(nil)
        let data = Self.mergeLatest(catalog, calendar)
        return Self.mergeLatest(data, memory).compactMapLatest { data, memory in
            let ((buckets, tasks), (schedule, today)) = data
            guard let schedule = CoreInteractor.evaluatedSchedule(schedule, today: today) else { return nil }
            return WrapUpStreamInputs(tasks: tasks, buckets: buckets, schedule: schedule, memory: memory, today: today)
        }
    }

    /// One value, then finished (the stand-in for a source that is not merged).
    nonisolated static func single<Value: Sendable>(_ value: Value) -> AsyncStream<Value> {
        let (stream, continuation) = AsyncStream<Value>.makeStream()
        continuation.yield(value)
        continuation.finish()
        return stream
    }
}

extension AsyncStream where Element: Sendable {
    /// Maps each element in order with a sync transform; a nil result is skipped. No equality filter
    /// (the outputs carry arrays of tasks; the consumers filter their own results).
    func compactMapLatest<Output: Sendable>(
        _ transform: @escaping @Sendable (Element) -> Output?
    ) -> AsyncStream<Output> {
        let source = self
        let (stream, continuation) = AsyncStream<Output>.makeStream()
        let reader = _Concurrency.Task {
            for await element in source {
                if let output = transform(element) { continuation.yield(output) }
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in reader.cancel() }
        return stream
    }

    /// Passes every element and finishes right after the first one that `isLast` accepts.
    /// Cancelling the returned stream cancels the reading of `self`.
    func finishing(after isLast: @escaping @Sendable (Element) -> Bool) -> AsyncStream<Element> {
        let source = self
        let (stream, continuation) = AsyncStream<Element>.makeStream()
        let reader = _Concurrency.Task {
            for await element in source {
                continuation.yield(element)
                if isLast(element) { break }
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in reader.cancel() }
        return stream
    }
}
