import Foundation
import SwiftData
import XCTest
@testable import ToDoSprint

/// SwiftDataSprintManager card memory (SC TSD 4, 5) on an in-memory store, plus one real relaunch on an
/// on-disk temporary store (SC AC-22). PATTERNS 10: Manager integration tests.
@MainActor
final class SwiftDataSprintManagerWrapUpCardTests: XCTestCase {
    typealias W = WrapUpFixtures
    typealias F = RolloverFixtures

    private struct RecordValues: Equatable {
        let sprintStartDayKey: Int?
        let isCompact: Bool
    }

    private func records(_ persistence: SwiftDataPersistenceService) throws -> [RecordValues] {
        let context = ModelContext(try persistence.container())
        return try context.fetch(FetchDescriptor<WrapUpCardRecord>())
            .map { RecordValues(sprintStartDayKey: $0.sprintStartDayKey, isCompact: $0.isCompact) }
            .sorted { ($0.sprintStartDayKey ?? 0) < ($1.sprintStartDayKey ?? 0) }
    }

    private func insertRecords(_ values: [RecordValues], into persistence: SwiftDataPersistenceService) throws {
        let context = ModelContext(try persistence.container())
        for value in values {
            let record = WrapUpCardRecord()
            record.sprintStartDayKey = value.sprintStartDayKey
            record.isCompact = value.isCompact
            context.insert(record)
        }
        try context.save()
    }

    private func makeStoreURL() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("TodoSprintTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: directory)
        }
        return directory.appendingPathComponent("TodoSprint.store")
    }

    // MARK: Mapping

    func test_SC_cardMemory_emptyStore_isNil_noRecord() async throws {
        // Given an empty store; When the card memory is read; Then nil, and no record was created by reading.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        let manager = SwiftDataSprintManager(persistence: persistence)

        let memory = try await manager.wrapUpCardMemory()

        XCTAssertNil(memory)
        XCTAssertEqual(try records(persistence), [])
    }

    func test_SC_AC14_setMemory_roundTrips_oneRecord_dayKey() async throws {
        // Given an empty store; When (sprint 1, compact) is set; Then it reads back equal, and one record holds
        // the day key 20291230 and isCompact true.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        let manager = SwiftDataSprintManager(persistence: persistence)

        try await manager.setWrapUpCardMemory(W.memory(compact: true))

        let memory = try await manager.wrapUpCardMemory()
        XCTAssertEqual(memory, W.memory(compact: true))
        XCTAssertEqual(try records(persistence), [RecordValues(sprintStartDayKey: 20_291_230, isCompact: true)])
    }

    func test_SC_setMemory_latestWins_stillOneRecord() async throws {
        // Given sprint 1's full memory is stored; When sprint 2's compact memory is set;
        // Then the read returns sprint 2's, and one record remains (no card history).
        let persistence = SwiftDataPersistenceService(inMemory: true)
        let manager = SwiftDataSprintManager(persistence: persistence)
        try await manager.setWrapUpCardMemory(W.memory(compact: false))

        try await manager.setWrapUpCardMemory(W.memory(F.s2Start, compact: true))

        let memory = try await manager.wrapUpCardMemory()
        XCTAssertEqual(memory, W.memory(F.s2Start, compact: true))
        XCTAssertEqual(try records(persistence), [RecordValues(sprintStartDayKey: 20_300_113, isCompact: true)])
    }

    func test_SC_recordWithNilKey_isNoMemory() async throws {
        // Given a record whose start key is nil; When the memory is read; Then nil.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        try insertRecords([RecordValues(sprintStartDayKey: nil, isCompact: true)], into: persistence)
        let manager = SwiftDataSprintManager(persistence: persistence)

        let memory = try await manager.wrapUpCardMemory()

        XCTAssertNil(memory)
    }

    func test_SC_severalRecords_latestStartWins_othersDeletedOnNextWrite() async throws {
        // Given two records (defensive): sprint 1 full and sprint 2 compact;
        // When the memory is read; Then sprint 2's (the latest start) wins;
        // When the next write happens; Then only one record remains.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        try insertRecords([RecordValues(sprintStartDayKey: 20_300_113, isCompact: true),
                           RecordValues(sprintStartDayKey: 20_291_230, isCompact: false)], into: persistence)
        let manager = SwiftDataSprintManager(persistence: persistence)

        let memory = try await manager.wrapUpCardMemory()
        XCTAssertEqual(memory, W.memory(F.s2Start, compact: true))

        try await manager.setWrapUpCardMemory(W.memory(F.s3Start, compact: false))

        XCTAssertEqual(try records(persistence), [RecordValues(sprintStartDayKey: 20_300_127, isCompact: false)])
    }

    // MARK: Compare-and-set (the recorder, SC TSD 6.4)

    func test_SC_AC1_replace_expectedNil_onEmptyStore_writes_true() async throws {
        // Given no memory; When the recorder replaces nil with (sprint 1, full); Then true and it is stored.
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))

        let written = try await manager.replaceWrapUpCardMemory(expected: nil, with: W.memory(compact: false))

        XCTAssertTrue(written)
        let memory = try await manager.wrapUpCardMemory()
        XCTAssertEqual(memory, W.memory(compact: false))
    }

    func test_SC_AC14_replace_userDismissedMeanwhile_false_compactKept() async throws {
        // Given the user's "Not now" stored (sprint 1, compact) after the recorder read nil;
        // When the recorder replaces nil with full; Then false and the memory stays compact.
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))
        try await manager.setWrapUpCardMemory(W.memory(compact: true))

        let written = try await manager.replaceWrapUpCardMemory(expected: nil, with: W.memory(compact: false))

        XCTAssertFalse(written)
        let memory = try await manager.wrapUpCardMemory()
        XCTAssertEqual(memory, W.memory(compact: true))
    }

    func test_SC_AC44_replace_fullWithCompact_whenStoredIsFull_true() async throws {
        // Given (sprint 1, full) stored; When the recorder replaces it with compact; Then true, compact stored.
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))
        try await manager.setWrapUpCardMemory(W.memory(compact: false))

        let written = try await manager.replaceWrapUpCardMemory(expected: W.memory(compact: false), with: W.memory(compact: true))

        XCTAssertTrue(written)
        let memory = try await manager.wrapUpCardMemory()
        XCTAssertEqual(memory, W.memory(compact: true))
    }

    func test_SC_replace_expectedDiffers_false_nothingWritten() async throws {
        // Given (sprint 1, compact) stored; When a replace expects (sprint 1, full) or another sprint's memory;
        // Then false each time and the stored value is unchanged.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        let manager = SwiftDataSprintManager(persistence: persistence)
        try await manager.setWrapUpCardMemory(W.memory(compact: true))

        let first = try await manager.replaceWrapUpCardMemory(expected: W.memory(compact: false), with: W.memory(F.s2Start, compact: false))
        let second = try await manager.replaceWrapUpCardMemory(expected: W.memory(F.s2Start, compact: true), with: W.memory(F.s2Start, compact: false))

        XCTAssertFalse(first)
        XCTAssertFalse(second)
        XCTAssertEqual(try records(persistence), [RecordValues(sprintStartDayKey: 20_291_230, isCompact: true)])
    }

    func test_SC_AC35_replace_staleMemoryOfEndedSprint_withNewSprint_true() async throws {
        // Given sprint 1's compact memory is stored (stale once sprint 2 is current);
        // When the recorder replaces it with (sprint 2, full); Then true and sprint 2's memory is stored.
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))
        try await manager.setWrapUpCardMemory(W.memory(compact: true))

        let written = try await manager.replaceWrapUpCardMemory(expected: W.memory(compact: true), with: W.memory(F.s2Start, compact: false))

        XCTAssertTrue(written)
        let memory = try await manager.wrapUpCardMemory()
        XCTAssertEqual(memory, W.memory(F.s2Start, compact: false))
    }

    // MARK: Stream

    func test_SC_memoryUpdates_currentValueThenEachWrite_equalValuesDropped() async throws {
        // Given an empty store; When the stream is followed while: full is set, full is set again (equal),
        // a lost compare-and-set happens, and compact is set;
        // Then it emits nil, full, compact and nothing for the equal write or the lost compare-and-set.
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))
        let recorder = StreamRecorder(manager.wrapUpCardMemoryUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await manager.setWrapUpCardMemory(W.memory(compact: false))
        _ = await recorder.waitForValues(2)
        try await manager.setWrapUpCardMemory(W.memory(compact: false))
        _ = try await manager.replaceWrapUpCardMemory(expected: nil, with: W.memory(F.s2Start, compact: false))
        try await manager.setWrapUpCardMemory(W.memory(compact: true))
        let values = await recorder.waitForValues(3)
        await settle()

        XCTAssertEqual(values, [nil, W.memory(compact: false), W.memory(compact: true)])
        XCTAssertEqual(recorder.values.count, 3)
    }

    func test_SC_memoryUpdates_storedValueFirst() async throws {
        // Given (sprint 1, compact) is stored; When the stream is followed; Then its first value is that memory.
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))
        try await manager.setWrapUpCardMemory(W.memory(compact: true))
        let recorder = StreamRecorder(manager.wrapUpCardMemoryUpdates())
        defer { recorder.cancel() }

        let first = await recorder.waitForValues(1).first

        XCTAssertEqual(first, .some(W.memory(compact: true)))
    }

    // MARK: Kept apart from the schedule (SC TSD 4)

    func test_SC_cardWrites_doNotTouchTheSchedule_orItsCompareAndSet() async throws {
        // Given sprint 1's schedule is stored; When card memory is written;
        // Then the schedule is unchanged and its compare-and-set against the stored schedule still succeeds.
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))
        let schedule = W.sprint1(evaluatedThrough: F.s1Start)
        _ = try await manager.startFirstSprint(schedule)

        try await manager.setWrapUpCardMemory(W.memory(compact: true))
        _ = try await manager.replaceWrapUpCardMemory(expected: W.memory(compact: true), with: W.memory(F.s2Start, compact: false))

        let storedSchedule = try await manager.schedule()
        XCTAssertEqual(storedSchedule, schedule)
        let advanced = W.sprint1(evaluatedThrough: W.checkDay)
        let replaced = try await manager.replaceSchedule(expected: schedule, with: advanced)
        XCTAssertTrue(replaced)
    }

    // MARK: Relaunch (AC-22)

    func test_SC_AC22_cardMemory_survivesARelaunch_onDisk() async throws {
        // Given a compact card memory was written by one launch to an on-disk store;
        // When a new service and manager open the same file; Then the same memory is read.
        let storeURL = try makeStoreURL()
        do {
            let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
            try await manager.setWrapUpCardMemory(W.memory(compact: true))
        }

        let relaunched = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
        let memory = try await relaunched.wrapUpCardMemory()

        XCTAssertEqual(memory, W.memory(compact: true))
    }
}
