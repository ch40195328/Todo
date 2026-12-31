import Foundation
import os
import SwiftData

/// Each call uses its own `ModelContext` from `persistence.container()`, created and used synchronously
/// inside the actor, so nothing is awaited between a fetch and its save (as `SwiftDataSprintManager`).
/// Each write saves once; a failed save rolls back and throws `PersistenceError.saveFailed`.
actor SwiftDataTaskManager: TaskManager {
    private let persistence: any PersistenceService
    private let logger = Logger(subsystem: "TodoSprint", category: "TaskManager")
    private var subscribers = StreamSubscribers<[Task]>()

    init(persistence: any PersistenceService) {
        self.persistence = persistence
    }

    /// Creation order (then id), every record that maps.
    func tasks() async throws -> [Task] {
        mapped(try records(in: try makeContext()))
    }

    nonisolated func taskUpdates() -> AsyncStream<[Task]> {
        let (stream, continuation) = AsyncStream<[Task]>.makeStream()
        let id = UUID()
        let registration = _Concurrency.Task { await self.register(id, continuation) }
        continuation.onTermination = { _ in
            registration.cancel()
            _Concurrency.Task { await self.unregister(id) }
        }
        return stream
    }

    func task(_ id: TaskID) async throws -> Task? {
        mapped(try records(in: try makeContext(), matching: id)).first
    }

    func tasks(inBucket id: BucketID) async throws -> [Task] {
        let context = try makeContext()
        let target: UUID? = id.rawValue
        let descriptor = FetchDescriptor<TaskRecord>(predicate: #Predicate { $0.bucketID == target })
        return mapped(try fetch(descriptor, in: context))
    }

    /// Upsert-safe: a record with the same id is overwritten rather than duplicated.
    func insert(_ task: Task) async throws {
        let context = try makeContext()
        let record = try records(in: context, matching: task.id).first ?? insertRecord(in: context)
        TaskRecordMapper.write(task, to: record)
        try save(context)
    }

    /// Throws `TaskActionError.taskNotFound` when no record has the task's id.
    func update(_ task: Task) async throws {
        let context = try makeContext()
        guard let record = try records(in: context, matching: task.id).first else {
            throw TaskActionError.taskNotFound
        }
        TaskRecordMapper.write(task, to: record)
        try save(context)
    }

    /// One save, all or none. Throws `TaskActionError.taskNotFound` when an id has no record.
    /// Nothing is written when an id is missing; an empty list writes nothing.
    func update(_ tasks: [Task]) async throws {
        guard !tasks.isEmpty else { return }
        let context = try makeContext()
        let byID = recordsByID(try records(in: context))
        guard tasks.allSatisfy({ byID[$0.id.rawValue] != nil }) else { throw TaskActionError.taskNotFound }
        for task in tasks {
            if let record = byID[task.id.rawValue] { TaskRecordMapper.write(task, to: record) }
        }
        try save(context)
    }

    /// SP TSD 4.4: one save for the replacements whose stored task equals `expected`; returns the skipped IDs.
    func replaceIfUnchanged(_ replacements: [TaskReplacement]) async throws -> Set<TaskID> {
        fatalError("Iteration 3 stub")
    }

    /// One save; upsert with the same ids and createdAt; idempotent.
    func restore(_ tasks: [Task]) async throws {
        guard !tasks.isEmpty else { return }
        let context = try makeContext()
        let byID = recordsByID(try records(in: context))
        for task in tasks {
            TaskRecordMapper.write(task, to: byID[task.id.rawValue] ?? insertRecord(in: context))
        }
        try save(context)
    }

    /// One save; unknown ids are ignored.
    func delete(_ ids: [TaskID]) async throws {
        let context = try makeContext()
        let targets = Set(ids.map(\.rawValue))
        let doomed = try records(in: context).filter { targets.contains($0.id) }
        guard !doomed.isEmpty else { return }
        doomed.forEach(context.delete)
        try save(context)
    }

    // MARK: - Private

    private func makeContext() throws -> ModelContext {
        let context = ModelContext(try persistence.container())
        context.autosaveEnabled = false
        return context
    }

    private func records(in context: ModelContext) throws -> [TaskRecord] {
        try fetch(FetchDescriptor<TaskRecord>(), in: context)
    }

    private func records(in context: ModelContext, matching id: TaskID) throws -> [TaskRecord] {
        let target = id.rawValue
        return try fetch(FetchDescriptor<TaskRecord>(predicate: #Predicate { $0.id == target }), in: context)
    }

    private func fetch(_ descriptor: FetchDescriptor<TaskRecord>, in context: ModelContext) throws -> [TaskRecord] {
        do {
            return try context.fetch(descriptor)
        } catch {
            logger.error("Reading tasks failed: \(error.localizedDescription, privacy: .public)")
            throw PersistenceError.loadFailed
        }
    }

    /// The first record per id (a duplicate, which no write path creates, is left untouched).
    private func recordsByID(_ records: [TaskRecord]) -> [UUID: TaskRecord] {
        Dictionary(records.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    private func insertRecord(in context: ModelContext) -> TaskRecord {
        let record = TaskRecord()
        context.insert(record)
        return record
    }

    /// Saves, then sends the new task list to every subscriber.
    private func save(_ context: ModelContext) throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            logger.error("Saving tasks failed: \(error.localizedDescription, privacy: .public)")
            throw PersistenceError.saveFailed
        }
        if let all = try? records(in: context) {
            subscribers.send(mapped(all))
        }
    }

    /// Records that fail to map are skipped and logged, never crash (TSD BT 3).
    private func mapped(_ records: [TaskRecord]) -> [Task] {
        var tasks: [Task] = []
        for record in records {
            if let task = TaskRecordMapper.task(from: record) {
                tasks.append(task)
            } else {
                logger.error("A stored task could not be read and was skipped.")
            }
        }
        return tasks.sorted { lhs, rhs in
            lhs.createdAt != rhs.createdAt
                ? lhs.createdAt < rhs.createdAt
                : lhs.id.rawValue.uuidString < rhs.id.rawValue.uuidString
        }
    }

    private func register(_ id: UUID, _ continuation: AsyncStream<[Task]>.Continuation) {
        guard !_Concurrency.Task.isCancelled else { return }
        do {
            subscribers.add(id, continuation, current: mapped(try records(in: try makeContext())))
        } catch {
            logger.error("Task stream could not read the current value.")
            subscribers.add(id, continuation)
        }
    }

    private func unregister(_ id: UUID) {
        subscribers.remove(id)
    }
}
