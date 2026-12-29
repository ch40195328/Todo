import Foundation
import Synchronization
@testable import ToDoSprint

/// In-memory `BucketManager` with the protocol's contract (BT TSD 4.2): `buckets()` in the order held
/// (creation order when the test inserts in creation order), `bucketUpdates()` emits the current value then
/// after every write (equal values dropped), `restore` is an upsert, `seedInboxIfNeeded` inserts once ever.
/// Each operation can be made to fail; a failing write changes nothing. Every call is recorded.
final class FakeBucketManager: BucketManager {
    enum Call: Equatable {
        case buckets
        case insert(Bucket)
        case rename(BucketID, String)
        case delete(BucketID)
        case restore(Bucket)
        case seedInboxIfNeeded(Bucket)
        case lastUsedBucketID
        case setLastUsedBucketID(BucketID)

        var isWrite: Bool {
            switch self {
            case .buckets, .lastUsedBucketID: false
            default: true
            }
        }
    }

    enum Operation: Hashable {
        case buckets, insert, rename, delete, restore, seed, lastUsed, setLastUsed
    }

    private struct State {
        var buckets: [Bucket]
        var inboxSeeded: Bool
        var lastUsed: BucketID?
        var calls: [Call] = []
        var failures: [Operation: PersistenceError] = [:]
        var continuations: [UUID: AsyncStream<[Bucket]>.Continuation] = [:]
    }

    private let state: Mutex<State>

    init(buckets: [Bucket] = [], inboxSeeded: Bool = false, lastUsedBucketID: BucketID? = nil) {
        state = Mutex(State(buckets: buckets, inboxSeeded: inboxSeeded, lastUsed: lastUsedBucketID))
    }

    // MARK: Test controls

    var storedBuckets: [Bucket] { state.withLock { $0.buckets } }
    var inboxSeeded: Bool { state.withLock { $0.inboxSeeded } }
    var storedLastUsedBucketID: BucketID? { state.withLock { $0.lastUsed } }
    var calls: [Call] { state.withLock { $0.calls } }
    var writeCalls: [Call] { calls.filter(\.isWrite) }
    var subscriberCount: Int { state.withLock { $0.continuations.count } }

    /// `nil` makes the operation succeed again.
    func fail(_ operation: Operation, with error: PersistenceError?) {
        state.withLock { $0.failures[operation] = error }
    }

    /// A change written elsewhere: replaces the stored buckets and emits.
    func setBuckets(_ buckets: [Bucket]) {
        let continuations = state.withLock { state -> [AsyncStream<[Bucket]>.Continuation] in
            state.buckets = buckets
            return Array(state.continuations.values)
        }
        for continuation in continuations { continuation.yield(buckets) }
    }

    // MARK: BucketManager

    func buckets() async throws -> [Bucket] {
        try state.withLock { state in
            state.calls.append(.buckets)
            if let error = state.failures[.buckets] { throw error }
            return state.buckets
        }
    }

    func bucketUpdates() -> AsyncStream<[Bucket]> {
        let (stream, continuation) = AsyncStream<[Bucket]>.makeStream()
        let id = UUID()
        let current = state.withLock { state -> [Bucket] in
            state.continuations[id] = continuation
            return state.buckets
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { state in state.continuations[id] = nil }
        }
        continuation.yield(current)
        return stream
    }

    func insert(_ bucket: Bucket) async throws {
        try write(.insert(bucket), operation: .insert) { state in
            state.buckets.append(bucket)
        }
    }

    func rename(_ id: BucketID, to name: String) async throws {
        try write(.rename(id, name), operation: .rename) { state in
            if let index = state.buckets.firstIndex(where: { $0.id == id }) {
                state.buckets[index].name = name
            }
        }
    }

    func delete(_ id: BucketID) async throws {
        try write(.delete(id), operation: .delete) { state in
            state.buckets.removeAll { $0.id == id }
        }
    }

    func restore(_ bucket: Bucket) async throws {
        try write(.restore(bucket), operation: .restore) { state in
            if let index = state.buckets.firstIndex(where: { $0.id == bucket.id }) {
                state.buckets[index] = bucket
            } else {
                let index = state.buckets.firstIndex(where: { $0.createdAt > bucket.createdAt }) ?? state.buckets.endIndex
                state.buckets.insert(bucket, at: index)
            }
        }
    }

    func seedInboxIfNeeded(_ inbox: Bucket) async throws -> Bool {
        var seeded = false
        try write(.seedInboxIfNeeded(inbox), operation: .seed) { state in
            guard !state.inboxSeeded else { return }
            state.inboxSeeded = true
            state.buckets.append(inbox)
            seeded = true
        }
        return seeded
    }

    func lastUsedBucketID() async throws -> BucketID? {
        try state.withLock { state in
            state.calls.append(.lastUsedBucketID)
            if let error = state.failures[.lastUsed] { throw error }
            return state.lastUsed
        }
    }

    func setLastUsedBucketID(_ id: BucketID) async throws {
        try write(.setLastUsedBucketID(id), operation: .setLastUsed) { state in
            state.lastUsed = id
        }
    }

    // MARK: Private

    /// Records the call, applies the change unless the operation fails, then emits when the buckets changed.
    private func write(_ call: Call, operation: Operation, _ change: (inout State) -> Void) throws {
        let (before, after, continuations) = try state.withLock { state throws -> ([Bucket], [Bucket], [AsyncStream<[Bucket]>.Continuation]) in
            state.calls.append(call)
            if let error = state.failures[operation] { throw error }
            let before = state.buckets
            change(&state)
            return (before, state.buckets, Array(state.continuations.values))
        }
        guard before != after else { return }
        for continuation in continuations { continuation.yield(after) }
    }
}
