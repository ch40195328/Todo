import Foundation
import SwiftData
import XCTest
@testable import ToDoSprint

/// SwiftDataSprintManager integration tests on an in-memory store (PATTERNS 10, SP TSD 3 and 4.3).
@MainActor
final class SwiftDataSprintManagerTests: XCTestCase {

    /// A schedule where every stored field differs, to prove the day-key mapping both ways:
    /// first Sun 30 Dec 2029, current 2 weeks from Sun 13 Jan 2030, next 3 weeks,
    /// previous Sun 30 Dec 2029, evaluated through Tue 15 Jan 2030.
    private func distinctSchedule() -> SprintSchedule {
        SprintSchedule(
            firstSprintStart: Fixtures.sprintOneStart,
            currentSprint: Sprint(start: Fixtures.sprintTwoStart, length: Fixtures.weeks(2),
                                  lastDay: Fixtures.day(2030, 1, 26), nextSprintStart: Fixtures.day(2030, 1, 27)),
            nextLength: Fixtures.weeks(3),
            previousSprintStart: Fixtures.sprintOneStart,
            evaluatedThrough: Fixtures.day(2030, 1, 15)
        )
    }

    /// The stored fields of one record, copied out while its context is alive.
    private struct RecordValues: Equatable {
        let firstSprintStartDayKey: Int?
        let currentSprintStartDayKey: Int?
        let currentLengthWeeks: Int
        let nextLengthWeeks: Int
        let previousSprintStartDayKey: Int?
        let evaluatedThroughDayKey: Int?
    }

    private func fetchRecords(_ persistence: SwiftDataPersistenceService) throws -> [RecordValues] {
        let context = ModelContext(try persistence.container())
        return try context.fetch(FetchDescriptor<SprintScheduleRecord>()).map {
            RecordValues(firstSprintStartDayKey: $0.firstSprintStartDayKey,
                         currentSprintStartDayKey: $0.currentSprintStartDayKey,
                         currentLengthWeeks: $0.currentLengthWeeks,
                         nextLengthWeeks: $0.nextLengthWeeks,
                         previousSprintStartDayKey: $0.previousSprintStartDayKey,
                         evaluatedThroughDayKey: $0.evaluatedThroughDayKey)
        }
    }

    func test_SP_AC4_schedule_isNilBeforeOnboarding() async throws {
        // Given an empty store; When reading the schedule; Then nil (onboarding not finished, no length assumed).
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))

        let schedule = try await manager.schedule()

        XCTAssertNil(schedule)
    }

    func test_SP_AC2_startFirstSprint_insertsAndReturnsSchedule() async throws {
        // Given an empty store; When the first sprint is started;
        // Then the schedule is stored and returned unchanged, and one record exists.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        let manager = SwiftDataSprintManager(persistence: persistence)

        let returned = try await manager.startFirstSprint(Fixtures.firstScheduleTwoWeeks())

        XCTAssertEqual(returned, Fixtures.firstScheduleTwoWeeks())
        let stored = try await manager.schedule()
        XCTAssertEqual(stored, Fixtures.firstScheduleTwoWeeks())
        XCTAssertEqual(try fetchRecords(persistence).count, 1)
    }

    func test_SP_AC11_startFirstSprint_twice_keepsTheFirstSchedule() async throws {
        // Given sprint 1 was started with 2 weeks;
        // When startFirstSprint is called again with another schedule (a double tap, a retry);
        // Then the stored one is returned, it is not overwritten, and still exactly one record (one active sprint) exists.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        let manager = SwiftDataSprintManager(persistence: persistence)
        _ = try await manager.startFirstSprint(Fixtures.firstScheduleTwoWeeks())

        let fourWeeks = Fixtures.weeks(4)
        let other = SprintSchedule(
            firstSprintStart: Fixtures.day(2030, 1, 3),
            currentSprint: Sprint(start: Fixtures.day(2030, 1, 3), length: fourWeeks,
                                  lastDay: Fixtures.day(2030, 1, 30), nextSprintStart: Fixtures.day(2030, 1, 31)),
            nextLength: fourWeeks, previousSprintStart: nil, evaluatedThrough: Fixtures.day(2030, 1, 3)
        )
        let returned = try await manager.startFirstSprint(other)

        XCTAssertEqual(returned, Fixtures.firstScheduleTwoWeeks())
        let stored = try await manager.schedule()
        XCTAssertEqual(stored, Fixtures.firstScheduleTwoWeeks())
        XCTAssertEqual(try fetchRecords(persistence).count, 1)
    }

    func test_SP_AC46_scheduleUpdates_emitsNilThenTheSchedule() async throws {
        // Given an empty store and a subscriber; Then it first receives nil;
        // When the first sprint starts; Then it receives the schedule.
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))
        let recorder = StreamRecorder(manager.scheduleUpdates())
        defer { recorder.cancel() }
        let initial = await recorder.waitForValues(1)
        XCTAssertEqual(initial, [nil])

        _ = try await manager.startFirstSprint(Fixtures.firstScheduleTwoWeeks())
        let values = await recorder.waitForValues(2)

        XCTAssertEqual(values, [nil, Fixtures.firstScheduleTwoWeeks()])
    }

    func test_SP_AC11_scheduleUpdates_secondStartFirstSprint_emitsNothingNew() async throws {
        // Given the schedule exists and a subscriber received it;
        // When startFirstSprint is called again; Then no new value is emitted (equal values dropped, nothing changed).
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))
        _ = try await manager.startFirstSprint(Fixtures.firstScheduleTwoWeeks())
        let recorder = StreamRecorder(manager.scheduleUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        _ = try await manager.startFirstSprint(distinctSchedule())
        let values = await recorder.waitForValues(2, timeout: .milliseconds(300))

        XCTAssertEqual(values, [Fixtures.firstScheduleTwoWeeks()])
    }

    func test_SP_AC28_secondManagerOverSameStore_seesStoredSchedule() async throws {
        // Given onboarding finished and the schedule was stored;
        // When the app is reopened (a new manager over the same store);
        // Then the same sprint, end date and length are read back, and its stream starts with them.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        _ = try await SwiftDataSprintManager(persistence: persistence).startFirstSprint(Fixtures.firstScheduleTwoWeeks())

        let reopened = SwiftDataSprintManager(persistence: persistence)
        let stored = try await reopened.schedule()

        XCTAssertEqual(stored, Fixtures.firstScheduleTwoWeeks())
        XCTAssertEqual(stored?.currentSprint.lastDay, Fixtures.sprintOneLastDay)
        XCTAssertEqual(stored?.nextLength, .default)

        let recorder = StreamRecorder(reopened.scheduleUpdates())
        defer { recorder.cancel() }
        let first = await recorder.waitForValues(1).first
        XCTAssertEqual(first, Fixtures.firstScheduleTwoWeeks())
    }

    func test_SP_AC28_dayKeys_writtenAsYyyymmdd_andMappedBack() async throws {
        // Given a schedule whose fields all differ; When stored;
        // Then the record holds yyyymmdd day keys and week counts, and a new manager maps it back to the same schedule.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        _ = try await SwiftDataSprintManager(persistence: persistence).startFirstSprint(distinctSchedule())

        XCTAssertEqual(try fetchRecords(persistence), [
            RecordValues(firstSprintStartDayKey: 20291230, currentSprintStartDayKey: 20300113,
                         currentLengthWeeks: 2, nextLengthWeeks: 3,
                         previousSprintStartDayKey: 20291230, evaluatedThroughDayKey: 20300115),
        ])

        let mappedBack = try await SwiftDataSprintManager(persistence: persistence).schedule()
        XCTAssertEqual(mappedBack, distinctSchedule())
    }

    func test_SP_AC4_recordWithoutStartKeys_readsAsNoSchedule() async throws {
        // Given a record exists but has no first or current start key (onboarding never finished);
        // When reading; Then nil, so onboarding shows again and no length is assumed.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        let context = ModelContext(try persistence.container())
        context.insert(SprintScheduleRecord())
        try context.save()

        let schedule = try await SwiftDataSprintManager(persistence: persistence).schedule()

        XCTAssertNil(schedule)
    }

    func test_SprintScheduleRecordMapping_lengthOutsideRange_fallsBackToDefault() async throws {
        // Given a stored record with lengths outside 1...4 weeks (9 and 0);
        // When reading; Then both lengths fall back to 2 weeks and the app does not crash (SP TSD 3).
        let persistence = SwiftDataPersistenceService(inMemory: true)
        let context = ModelContext(try persistence.container())
        let record = SprintScheduleRecord()
        record.firstSprintStartDayKey = 20291230
        record.currentSprintStartDayKey = 20291230
        record.currentLengthWeeks = 9
        record.nextLengthWeeks = 0
        record.evaluatedThroughDayKey = 20291230
        context.insert(record)
        try context.save()

        let schedule = try await SwiftDataSprintManager(persistence: persistence).schedule()

        XCTAssertEqual(schedule?.currentSprint.length, .default)
        XCTAssertEqual(schedule?.nextLength, .default)
        XCTAssertEqual(schedule?.currentSprint.lastDay, Fixtures.sprintOneLastDay)
    }
}
