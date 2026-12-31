import Foundation
import os
import SwiftData

/// The sprint schedule store and the wrap-up card memory. TSD SP 4.3 (no next-length write yet), SC TSD 5.
protocol SprintManager: Sendable {
    /// Nil until onboarding ends.
    func schedule() async throws -> SprintSchedule?
    /// The current value, then on every change; equal consecutive values dropped.
    func scheduleUpdates() -> AsyncStream<SprintSchedule?>
    /// Inserts only if none exists; otherwise returns the stored one. Throws `PersistenceError`.
    func startFirstSprint(_ schedule: SprintSchedule) async throws -> SprintSchedule
    /// Compare-and-set for the day evaluation (SP TSD 4.3, 9.3): writes `updated` only when the stored
    /// schedule equals `expected` and returns true; otherwise writes nothing and returns false.
    /// One save; a failed save rolls back and throws `PersistenceError.saveFailed`.
    func replaceSchedule(expected: SprintSchedule, with updated: SprintSchedule) async throws -> Bool

    // MARK: Wrap-up card memory (SC TSD 4, 5). A failed save rolls back and throws
    // `PersistenceError.saveFailed`; each write saves once.

    /// Nil when no record exists or its start key is nil. Several records: the latest start wins.
    func wrapUpCardMemory() async throws -> WrapUpCardMemory?
    /// The current value, then after every write; equal consecutive values dropped.
    func wrapUpCardMemoryUpdates() -> AsyncStream<WrapUpCardMemory?>
    /// User actions ("Not now", closing S-03): a plain set, latest wins.
    func setWrapUpCardMemory(_ memory: WrapUpCardMemory) async throws
    /// Compare-and-set for the card recorder (SC TSD 6.4): writes `updated` only when the stored value
    /// equals `expected` and returns true; otherwise writes nothing and returns false.
    func replaceWrapUpCardMemory(expected: WrapUpCardMemory?, with updated: WrapUpCardMemory) async throws -> Bool
}

/// Each call uses its own `ModelContext`, created and used synchronously inside the actor.
actor SwiftDataSprintManager: SprintManager {
    private let persistence: any PersistenceService
    private let logger = Logger(subsystem: "TodoSprint", category: "SprintManager")
    private var subscribers = StreamSubscribers<SprintSchedule?>()
    /// Subscribers of `wrapUpCardMemoryUpdates()` (`SwiftDataSprintManager+WrapUpCard.swift`).
    var wrapUpCardSubscribers = StreamSubscribers<WrapUpCardMemory?>()

    init(persistence: any PersistenceService) {
        self.persistence = persistence
    }

    func schedule() async throws -> SprintSchedule? {
        let context = try makeContext()
        return storedSchedule(in: try records(in: context))
    }

    nonisolated func scheduleUpdates() -> AsyncStream<SprintSchedule?> {
        let (stream, continuation) = AsyncStream<SprintSchedule?>.makeStream()
        let id = UUID()
        let registration = _Concurrency.Task { await self.register(id, continuation) }
        continuation.onTermination = { _ in
            registration.cancel()
            _Concurrency.Task { await self.unregister(id) }
        }
        return stream
    }

    func startFirstSprint(_ schedule: SprintSchedule) async throws -> SprintSchedule {
        let context = try makeContext()
        let existing = try records(in: context)
        if let stored = storedSchedule(in: existing) {
            return stored
        }
        let record = existing.first ?? insertRecord(in: context)
        SprintScheduleRecordMapper.write(schedule, to: record)
        do {
            try context.save()
        } catch {
            context.rollback()
            logger.error("Saving the first sprint failed: \(error.localizedDescription, privacy: .public)")
            throw PersistenceError.saveFailed
        }
        subscribers.send(schedule)
        return schedule
    }

    /// The winning record (earliest first sprint start) gets `updated`; other records are deleted in the
    /// same save (SP TSD 3, defensive).
    func replaceSchedule(expected: SprintSchedule, with updated: SprintSchedule) async throws -> Bool {
        let context = try makeContext()
        let existing = try records(in: context)
        guard storedSchedule(in: existing) == expected, let winner = winningRecord(in: existing) else { return false }
        SprintScheduleRecordMapper.write(updated, to: winner)
        existing.filter { $0 !== winner }.forEach(context.delete)
        do {
            try context.save()
        } catch {
            context.rollback()
            logger.error("Saving the sprint schedule failed: \(error.localizedDescription, privacy: .public)")
            throw PersistenceError.saveFailed
        }
        subscribers.send(updated)
        return true
    }

    // MARK: - Private

    /// Internal so the card memory extension can use it.
    func makeContext() throws -> ModelContext {
        let context = ModelContext(try persistence.container())
        context.autosaveEnabled = false
        return context
    }

    private func records(in context: ModelContext) throws -> [SprintScheduleRecord] {
        do {
            return try context.fetch(FetchDescriptor<SprintScheduleRecord>())
        } catch {
            logger.error("Reading the sprint schedule failed: \(error.localizedDescription, privacy: .public)")
            throw PersistenceError.loadFailed
        }
    }

    private func insertRecord(in context: ModelContext) -> SprintScheduleRecord {
        let record = SprintScheduleRecord()
        context.insert(record)
        return record
    }

    /// The mapped schedule; with several records (defensive) the earliest first sprint start wins.
    private func storedSchedule(in records: [SprintScheduleRecord]) -> SprintSchedule? {
        let mapped = records.compactMap(SprintScheduleRecordMapper.schedule(from:))
        if mapped.contains(where: \.fellBack) {
            logger.error("A stored sprint length was outside 1...4 weeks; the default was used.")
        }
        return mapped.map(\.schedule).min { $0.firstSprintStart < $1.firstSprintStart }
    }

    /// The record whose mapped schedule `storedSchedule(in:)` returns.
    private func winningRecord(in records: [SprintScheduleRecord]) -> SprintScheduleRecord? {
        records
            .compactMap { record in SprintScheduleRecordMapper.schedule(from: record).map { (record, $0.schedule) } }
            .min { $0.1.firstSprintStart < $1.1.firstSprintStart }?
            .0
    }

    private func register(_ id: UUID, _ continuation: AsyncStream<SprintSchedule?>.Continuation) {
        guard !_Concurrency.Task.isCancelled else { return }
        do {
            let context = try makeContext()
            subscribers.add(id, continuation, current: storedSchedule(in: try records(in: context)))
        } catch {
            logger.error("Schedule stream could not read the current value.")
            subscribers.add(id, continuation)
        }
    }

    private func unregister(_ id: UUID) {
        subscribers.remove(id)
    }
}
