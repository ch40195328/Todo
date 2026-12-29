import Foundation

/// The subscribers of one value stream, kept inside a Manager actor.
/// Each subscriber gets the current value first, then each change; equal consecutive values are dropped per subscriber.
struct StreamSubscribers<Value: Equatable & Sendable> {
    private struct Entry {
        let continuation: AsyncStream<Value>.Continuation
        var hasValue: Bool
        var last: Value?
    }

    private var entries: [UUID: Entry] = [:]

    /// Adds a subscriber and yields `current` to it.
    mutating func add(_ id: UUID, _ continuation: AsyncStream<Value>.Continuation, current: Value) {
        entries[id] = Entry(continuation: continuation, hasValue: true, last: current)
        continuation.yield(current)
    }

    /// Adds a subscriber with no value yet (the current value could not be read).
    mutating func add(_ id: UUID, _ continuation: AsyncStream<Value>.Continuation) {
        entries[id] = Entry(continuation: continuation, hasValue: false, last: nil)
    }

    mutating func remove(_ id: UUID) {
        entries[id] = nil
    }

    /// Yields `value` to every subscriber whose last value differs.
    mutating func send(_ value: Value) {
        for (id, entry) in entries where !(entry.hasValue && entry.last == value) {
            entry.continuation.yield(value)
            entries[id] = Entry(continuation: entry.continuation, hasValue: true, last: value)
        }
    }
}
