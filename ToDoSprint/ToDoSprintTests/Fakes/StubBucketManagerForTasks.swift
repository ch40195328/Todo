import Foundation
import Synchronization
@testable import ToDoSprint

/// In-memory `BucketManager` for the Track 2 CoreInteractor tests (task editor, bucket detail).
/// Keeps creation order, emits on `bucketUpdates()` after every write (current value first, equal
/// consecutive values dropped per subscriber) and records the calls. Writes can be made to fail.
final class StubBucketManagerForTasks: BucketManager {
    enum Call: Equatable {
        case insert(Bucket)
        case rename(BucketID, String)
        case delete(BucketID)
        case restore(Bucket)
        case setLastUsedBucketID(BucketID)
    }

    private struct Subscriber {
        let continuation: AsyncStream<[Bucket]>.Continuation
        var last: [Bucket]?
    }

    private struct State {
        var stored: [Bucket]
        var lastUsed: BucketID?
        var calls: [Call] = []
        var insertError: PersistenceError?
        var deleteError: PersistenceError?
        var setLastUsedError: PersistenceError?
        var subscribers: [UUID: Subscriber] = [:]
    }

    private let state: Mutex<State>

    init(buckets: [Bucket] = [], lastUsedBucketID: BucketID? = nil) {
        state = Mutex(State(stored: buckets, lastUsed: lastUsedBucketID))
    }

    // MARK: Test controls

    var storedBuckets: [Bucket] { state.withLock { $0.stored } }
    var storedLastUsedBucketID: BucketID? { state.withLock { $0.lastUsed } }
    var calls: [Call] { state.withLock { $0.calls } }

    var insertedBuckets: [Bucket] {
        calls.compactMap { call in
            if case .insert(let bucket) = call { return bucket }
            return nil
        }
    }

    var setLastUsedCalls: [BucketID] {
        calls.compactMap { call in
            if case .setLastUsedBucketID(let id) = call { return id }
            return nil
        }
    }

    func failInsert(with error: PersistenceError?) { state.withLock { $0.insertError = error } }
    func failDelete(with error: PersistenceError?) { state.withLock { $0.deleteError = error } }
    func failSetLastUsed(with error: PersistenceError?) { state.withLock { $0.setLastUsedError = error } }

    // MARK: BucketManager

    func buckets() async throws -> [Bucket] {
        state.withLock { $0.stored }
    }

    func bucketUpdates() -> AsyncStream<[Bucket]> {
        let (stream, continuation) = AsyncStream<[Bucket]>.makeStream()
        let id = UUID()
        let current = state.withLock { state -> [Bucket] in
            state.subscribers[id] = Subscriber(continuation: continuation, last: state.stored)
            return state.stored
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { state in
                state.subscribers[id] = nil
            }
        }
        continuation.yield(current)
        return stream
    }

    func insert(_ bucket: Bucket) async throws {
        let error = state.withLock { state -> PersistenceError? in
            state.calls.append(.insert(bucket))
            if let error = state.insertError { return error }
            state.stored.append(bucket)
            return nil
        }
        if let error { throw error }
        broadcast()
    }

    func rename(_ id: BucketID, to name: String) async throws {
        state.withLock { state in
            state.calls.append(.rename(id, name))
            if let index = state.stored.firstIndex(where: { $0.id == id }) {
                state.stored[index].name = name
            }
        }
        broadcast()
    }

    func delete(_ id: BucketID) async throws {
        let error = state.withLock { state -> PersistenceError? in
            state.calls.append(.delete(id))
            if let error = state.deleteError { return error }
            state.stored.removeAll { $0.id == id }
            return nil
        }
        if let error { throw error }
        broadcast()
    }

    func restore(_ bucket: Bucket) async throws {
        state.withLock { state in
            state.calls.append(.restore(bucket))
            if !state.stored.contains(where: { $0.id == bucket.id }) {
                state.stored.append(bucket)
                state.stored.sort { $0.createdAt < $1.createdAt }
            }
        }
        broadcast()
    }

    func seedInboxIfNeeded(_ inbox: Bucket) async throws -> Bool {
        false
    }

    func lastUsedBucketID() async throws -> BucketID? {
        state.withLock { $0.lastUsed }
    }

    func setLastUsedBucketID(_ id: BucketID) async throws {
        let error = state.withLock { state -> PersistenceError? in
            state.calls.append(.setLastUsedBucketID(id))
            if let error = state.setLastUsedError { return error }
            state.lastUsed = id
            return nil
        }
        if let error { throw error }
    }

    // MARK: Private

    private func broadcast() {
        let pending = state.withLock { state -> [(AsyncStream<[Bucket]>.Continuation, [Bucket])] in
            var result: [(AsyncStream<[Bucket]>.Continuation, [Bucket])] = []
            for (id, subscriber) in state.subscribers where subscriber.last != state.stored {
                result.append((subscriber.continuation, state.stored))
                state.subscribers[id]?.last = state.stored
            }
            return result
        }
        for (continuation, value) in pending { continuation.yield(value) }
    }
}
