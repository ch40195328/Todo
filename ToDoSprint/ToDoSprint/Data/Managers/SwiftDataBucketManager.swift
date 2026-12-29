import Foundation
import os
import SwiftData

/// Each call uses its own `ModelContext` from `persistence.container()` (as `SwiftDataSprintManager`),
/// so the object graph can be built before the store opens and "Try Again" just calls again.
/// Each write saves once; after a successful write the subscribers get the new bucket list.
actor SwiftDataBucketManager: BucketManager {
    private let persistence: any PersistenceService
    private let logger = Logger(subsystem: "TodoSprint", category: "BucketManager")
    private var subscribers = StreamSubscribers<[Bucket]>()

    init(persistence: any PersistenceService) {
        self.persistence = persistence
    }

    func buckets() async throws -> [Bucket] {
        try buckets(in: makeContext())
    }

    nonisolated func bucketUpdates() -> AsyncStream<[Bucket]> {
        let (stream, continuation) = AsyncStream<[Bucket]>.makeStream()
        let id = UUID()
        let registration = _Concurrency.Task { await self.register(id, continuation) }
        continuation.onTermination = { _ in
            registration.cancel()
            _Concurrency.Task { await self.unregister(id) }
        }
        return stream
    }

    func insert(_ bucket: Bucket) async throws {
        let context = try makeContext()
        BucketRecordMapper.write(bucket, to: insertRecord(in: context))
        try save(context, "Inserting a bucket")
    }

    /// Throws `TaskActionError.bucketNotFound` when no bucket has this id.
    func rename(_ id: BucketID, to name: String) async throws {
        let context = try makeContext()
        guard let record = try record(id, in: context) else { throw TaskActionError.bucketNotFound }
        record.name = name
        try save(context, "Renaming a bucket")
    }

    /// A bucket that no longer exists is left alone; nothing is written.
    func delete(_ id: BucketID) async throws {
        let context = try makeContext()
        guard let record = try record(id, in: context) else { return }
        context.delete(record)
        try save(context, "Deleting a bucket")
    }

    func restore(_ bucket: Bucket) async throws {
        let context = try makeContext()
        let record = try record(bucket.id, in: context) ?? insertRecord(in: context)
        BucketRecordMapper.write(bucket, to: record)
        try save(context, "Restoring a bucket")
    }

    func seedInboxIfNeeded(_ inbox: Bucket) async throws -> Bool {
        let context = try makeContext()
        let state = try catalogState(in: context)
        guard !state.inboxSeeded else { return false }
        let record = insertRecord(in: context)
        BucketRecordMapper.write(inbox, to: record)
        state.inboxSeeded = true
        try save(context, "Seeding the Inbox")
        return true
    }

    func lastUsedBucketID() async throws -> BucketID? {
        let states = try fetch(BucketCatalogStateRecord.self, in: try makeContext())
        return states.compactMap(\.lastUsedBucketID).first.map(BucketID.init(rawValue:))
    }

    func setLastUsedBucketID(_ id: BucketID) async throws {
        let context = try makeContext()
        try catalogState(in: context).lastUsedBucketID = id.rawValue
        try save(context, "Saving the last used bucket")
    }

    // MARK: - Private

    private func makeContext() throws -> ModelContext {
        let context = ModelContext(try persistence.container())
        context.autosaveEnabled = false
        return context
    }

    private func fetch<Model: PersistentModel>(_ type: Model.Type, in context: ModelContext) throws -> [Model] {
        do {
            return try context.fetch(FetchDescriptor<Model>())
        } catch {
            logger.error("Reading \(String(describing: type), privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
            throw PersistenceError.loadFailed
        }
    }

    private func record(_ id: BucketID, in context: ModelContext) throws -> BucketRecord? {
        try fetch(BucketRecord.self, in: context).first { $0.id == id.rawValue }
    }

    private func insertRecord(in context: ModelContext) -> BucketRecord {
        let record = BucketRecord()
        context.insert(record)
        return record
    }

    /// The one catalog state row, inserted (unsaved) when the store has none yet.
    private func catalogState(in context: ModelContext) throws -> BucketCatalogStateRecord {
        let states = try fetch(BucketCatalogStateRecord.self, in: context)
        if let seeded = states.first(where: \.inboxSeeded) { return seeded }
        if let first = states.first { return first }
        let state = BucketCatalogStateRecord()
        context.insert(state)
        return state
    }

    /// Saves once; on failure rolls back and throws `saveFailed`. On success notifies subscribers.
    private func save(_ context: ModelContext, _ action: String) throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            logger.error("\(action, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
            throw PersistenceError.saveFailed
        }
        if let current = try? buckets(in: context) {
            subscribers.send(current)
        }
    }

    private func register(_ id: UUID, _ continuation: AsyncStream<[Bucket]>.Continuation) {
        guard !_Concurrency.Task.isCancelled else { return }
        do {
            subscribers.add(id, continuation, current: try buckets(in: makeContext()))
        } catch {
            logger.error("Bucket stream could not read the current value.")
            subscribers.add(id, continuation)
        }
    }

    private func buckets(in context: ModelContext) throws -> [Bucket] {
        BucketRecordMapper.buckets(from: try fetch(BucketRecord.self, in: context))
    }

    private func unregister(_ id: UUID) {
        subscribers.remove(id)
    }
}
