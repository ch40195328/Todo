import Foundation
import os
import SwiftData

private let wrapUpCardLogger = Logger(subsystem: "TodoSprint", category: "SprintManager.WrapUpCard")

/// The wrap-up card memory of `SwiftDataSprintManager` (SC TSD 4, 5): `WrapUpCardRecord`, mapped by
/// `WrapUpCardRecordMapper`. Kept apart from the schedule record, so card writes never conflict with
/// the schedule compare-and-set. Each write saves once; a failed save rolls back and throws
/// `PersistenceError.saveFailed`. Track A.
extension SwiftDataSprintManager {
    func wrapUpCardMemory() async throws -> WrapUpCardMemory? {
        let context = try makeContext()
        return WrapUpCardRecordMapper.storedMemory(in: try wrapUpCardRecords(in: context))
    }

    nonisolated func wrapUpCardMemoryUpdates() -> AsyncStream<WrapUpCardMemory?> {
        let (stream, continuation) = AsyncStream<WrapUpCardMemory?>.makeStream()
        let id = UUID()
        let registration = _Concurrency.Task { await self.registerWrapUpCard(id, continuation) }
        continuation.onTermination = { _ in
            registration.cancel()
            _Concurrency.Task { await self.unregisterWrapUpCard(id) }
        }
        return stream
    }

    /// A plain set: latest wins.
    func setWrapUpCardMemory(_ memory: WrapUpCardMemory) async throws {
        let context = try makeContext()
        try writeWrapUpCard(memory, records: try wrapUpCardRecords(in: context), in: context)
    }

    /// Writes only when the stored memory equals `expected` (nil: no memory).
    func replaceWrapUpCardMemory(expected: WrapUpCardMemory?, with updated: WrapUpCardMemory) async throws -> Bool {
        let context = try makeContext()
        let existing = try wrapUpCardRecords(in: context)
        guard WrapUpCardRecordMapper.storedMemory(in: existing) == expected else { return false }
        try writeWrapUpCard(updated, records: existing, in: context)
        return true
    }

    // MARK: - Private

    /// Writes `memory` to the winning record (or a new one) and deletes the others in the same save.
    private func writeWrapUpCard(
        _ memory: WrapUpCardMemory,
        records: [WrapUpCardRecord],
        in context: ModelContext
    ) throws {
        let winner = WrapUpCardRecordMapper.winningRecord(in: records) ?? {
            let record = WrapUpCardRecord()
            context.insert(record)
            return record
        }()
        WrapUpCardRecordMapper.write(memory, to: winner)
        records.filter { $0 !== winner }.forEach(context.delete)
        do {
            try context.save()
        } catch {
            context.rollback()
            wrapUpCardLogger.error("Saving the card memory failed: \(error.localizedDescription, privacy: .public)")
            throw PersistenceError.saveFailed
        }
        wrapUpCardSubscribers.send(memory)
    }

    private func wrapUpCardRecords(in context: ModelContext) throws -> [WrapUpCardRecord] {
        do {
            return try context.fetch(FetchDescriptor<WrapUpCardRecord>())
        } catch {
            wrapUpCardLogger.error("Reading the card memory failed: \(error.localizedDescription, privacy: .public)")
            throw PersistenceError.loadFailed
        }
    }

    private func registerWrapUpCard(_ id: UUID, _ continuation: AsyncStream<WrapUpCardMemory?>.Continuation) {
        guard !_Concurrency.Task.isCancelled else { return }
        do {
            let context = try makeContext()
            let current = WrapUpCardRecordMapper.storedMemory(in: try wrapUpCardRecords(in: context))
            wrapUpCardSubscribers.add(id, continuation, current: current)
        } catch {
            wrapUpCardLogger.error("Card memory stream could not read the current value.")
            wrapUpCardSubscribers.add(id, continuation)
        }
    }

    private func unregisterWrapUpCard(_ id: UUID) {
        wrapUpCardSubscribers.remove(id)
    }
}
