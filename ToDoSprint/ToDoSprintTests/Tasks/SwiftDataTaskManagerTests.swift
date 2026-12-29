import Foundation
import SwiftData
import XCTest
@testable import ToDoSprint

/// SwiftDataTaskManager integration tests (BT TSD 3, 4.2) on in-memory SwiftData, plus a real relaunch on
/// an on-disk temporary store (AC-14, AC-19). Day keys are yyyymmdd; no Date is stored for deadlines.
@MainActor
final class SwiftDataTaskManagerTests: XCTestCase {

    private typealias F = TasksFixtures

    /// A store that never opens.
    private final class UnopenableStoreForTasks: PersistenceService {
        func container() throws -> ModelContainer { throw PersistenceError.loadFailed }
    }

    private func makeInMemory() -> (SwiftDataTaskManager, SwiftDataPersistenceService) {
        let persistence = SwiftDataPersistenceService(inMemory: true)
        return (SwiftDataTaskManager(persistence: persistence), persistence)
    }

    private func records(_ persistence: SwiftDataPersistenceService) throws -> [TaskRecord] {
        let context = ModelContext(try persistence.container())
        return try context.fetch(FetchDescriptor<TaskRecord>())
    }

    private func makeStoreURL() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("TodoSprintTaskTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: directory)
        }
        return directory.appendingPathComponent("TodoSprint.store")
    }

    // MARK: Insert and read

    func test_BT_AC6_insert_thenRead_roundTripsEveryField() async throws {
        // Given an empty store; When Firm, Soft and Someday tasks (efforts 2, 3, 10) are inserted;
        // Then tasks() returns them equal to what was inserted, in insertion order.
        let (manager, _) = makeInMemory()
        let tenHours = F.task(4, title: "Tax return", effort: 10, deadline: .someday, bucket: F.inbox,
                              createdAt: Fixtures.utc(2030, 1, 2, 7))

        try await manager.insert(F.callBank)
        try await manager.insert(F.renewPassport)
        try await manager.insert(tenHours)

        let stored = try await manager.tasks()
        XCTAssertEqual(Set(stored), [F.callBank, F.renewPassport, tenHours])
        XCTAssertEqual(stored.count, 3)
    }

    func test_BT_task_byID_foundAndMissing() async throws {
        // Given "Call bank" stored; Then task(id) returns it, and an unknown id returns nil.
        let (manager, _) = makeInMemory()
        try await manager.insert(F.callBank)

        let found = try await manager.task(F.callBank.id)
        let missing = try await manager.task(F.taskID(77))
        XCTAssertEqual(found, F.callBank)
        XCTAssertNil(missing)
    }

    func test_BT_AC13_tasksInBucket_returnsOnlyThatBucket() async throws {
        // Given tasks in Work and Home; Then tasks(inBucket: Home) returns only Home's, and an empty bucket returns none.
        let (manager, _) = makeInMemory()
        for task in [F.callBank, F.renewPassport, F.bookDentist] { try await manager.insert(task) }

        let home = try await manager.tasks(inBucket: F.home.id)
        let inbox = try await manager.tasks(inBucket: F.inbox.id)
        XCTAssertEqual(Set(home), [F.renewPassport, F.bookDentist])
        XCTAssertTrue(inbox.isEmpty)
    }

    // MARK: Day keys

    func test_BT_dayKeys_firmAndSoftStoredAsYyyymmdd_somedayNil() async throws {
        // Given Firm due Thu 10 Jan 2030, Soft due Wed 16 Jan 2030 and Someday;
        // When inserted; Then the records hold 20300110 "firm", 20300116 "soft", and nil "someday".
        let (manager, persistence) = makeInMemory()
        for task in [F.callBank, F.renewPassport, F.bookDentist] { try await manager.insert(task) }

        let byID = Dictionary(uniqueKeysWithValues: try records(persistence).map { ($0.id, $0) })
        XCTAssertEqual(byID[F.callBank.id.rawValue]?.deadlineKindRaw, "firm")
        XCTAssertEqual(byID[F.callBank.id.rawValue]?.deadlineDayKey, 20300110)
        XCTAssertEqual(byID[F.renewPassport.id.rawValue]?.deadlineKindRaw, "soft")
        XCTAssertEqual(byID[F.renewPassport.id.rawValue]?.deadlineDayKey, 20300116)
        XCTAssertEqual(byID[F.bookDentist.id.rawValue]?.deadlineKindRaw, "someday")
        XCTAssertNil(byID[F.bookDentist.id.rawValue]?.deadlineDayKey)
        XCTAssertEqual(byID[F.callBank.id.rawValue]?.effortPoints, 2)
        XCTAssertEqual(byID[F.callBank.id.rawValue]?.bucketID, F.work.id.rawValue)
        XCTAssertEqual(byID[F.callBank.id.rawValue]?.title, "Call bank")
        XCTAssertEqual(byID[F.callBank.id.rawValue]?.createdAt, F.callBank.createdAt)
    }

    func test_BT_dayKeys_yearAndMonthBoundaries() async throws {
        // Given deadlines on 31 Dec 2029 and 29 Feb 2032 (leap day); Then keys 20291231 and 20320229, read back equal.
        let (manager, persistence) = makeInMemory()
        let dec31 = F.task(30, title: "Year end", deadline: .firm(Fixtures.day(2029, 12, 31)))
        let leap = F.task(31, title: "Leap day", deadline: .soft(Fixtures.day(2032, 2, 29)))
        try await manager.insert(dec31)
        try await manager.insert(leap)

        let keys = Dictionary(uniqueKeysWithValues: try records(persistence).map { ($0.id, $0.deadlineDayKey) })
        XCTAssertEqual(keys[dec31.id.rawValue], 20291231)
        XCTAssertEqual(keys[leap.id.rawValue], 20320229)
        let readDec31 = try await manager.task(dec31.id)
        let readLeap = try await manager.task(leap.id)
        XCTAssertEqual(readDec31, dec31)
        XCTAssertEqual(readLeap, leap)
    }

    // MARK: Update (AC-11, AC-13, AC-14)

    func test_BT_AC14_update_changesEveryEditedField() async throws {
        // Given "Call bank" stored; When updated to "Call the bank", 5h, Soft due Wed 16 Jan, in Home;
        // Then reading it back gives the updated task, with the same id and createdAt.
        let (manager, _) = makeInMemory()
        try await manager.insert(F.callBank)
        var edited = F.callBank
        edited.title = "Call the bank"
        edited.effort = F.effort(5)
        edited.deadline = .soft(F.wed16Jan)
        edited.bucketID = F.home.id

        try await manager.update(edited)

        let read = try await manager.task(F.callBank.id)
        let all = try await manager.tasks()
        XCTAssertEqual(read, edited)
        XCTAssertEqual(all.count, 1, "update must not insert a second record")
    }

    func test_BT_AC11_update_toSomeday_storesNilDayKey() async throws {
        // Given "Call bank" Firm due Thu 10 Jan stored; When updated to Someday;
        // Then the record has kind "someday" and no day key, and it reads back as .someday.
        let (manager, persistence) = makeInMemory()
        try await manager.insert(F.callBank)
        var someday = F.callBank
        someday.deadline = .someday

        try await manager.update(someday)

        let record = try records(persistence).first { $0.id == F.callBank.id.rawValue }
        XCTAssertEqual(record?.deadlineKindRaw, "someday")
        XCTAssertNil(record?.deadlineDayKey)
        let read = try await manager.task(F.callBank.id)
        XCTAssertEqual(read?.deadline, .someday)
    }

    func test_BT_AC13_update_moveBucket_tasksInBucketFollows() async throws {
        // Given "Call bank" in Work; When moved to Home; Then Work has none and Home has it.
        let (manager, _) = makeInMemory()
        try await manager.insert(F.callBank)
        var moved = F.callBank
        moved.bucketID = F.home.id

        try await manager.update(moved)

        let work = try await manager.tasks(inBucket: F.work.id)
        let home = try await manager.tasks(inBucket: F.home.id)
        XCTAssertTrue(work.isEmpty)
        XCTAssertEqual(home, [moved])
    }

    // MARK: Delete

    func test_BT_delete_removesOnlyTheGivenIds() async throws {
        // Given three tasks; When two are deleted in one call; Then only the third remains.
        let (manager, _) = makeInMemory()
        for task in [F.callBank, F.renewPassport, F.bookDentist] { try await manager.insert(task) }

        try await manager.delete([F.callBank.id, F.bookDentist.id])

        let remaining = try await manager.tasks()
        XCTAssertEqual(remaining, [F.renewPassport])
    }

    // MARK: Streams

    func test_BT_taskUpdates_currentValueThenEveryWrite() async throws {
        // Given an empty store and a subscriber; When a task is inserted, updated, then deleted;
        // Then the stream emits [], [task], [edited], [] in order.
        let (manager, _) = makeInMemory()
        let recorder = StreamRecorder(manager.taskUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await manager.insert(F.callBank)
        _ = await recorder.waitForValues(2)
        var edited = F.callBank
        edited.title = "Call the bank"
        try await manager.update(edited)
        _ = await recorder.waitForValues(3)
        try await manager.delete([F.callBank.id])
        let values = await recorder.waitForValues(4)

        XCTAssertEqual(values, [[], [F.callBank], [edited], []])
    }

    func test_BT_taskUpdates_newSubscriber_getsCurrentValueFirst() async throws {
        // Given "Call bank" stored; When a new subscriber attaches; Then its first value is [Call bank].
        let (manager, _) = makeInMemory()
        try await manager.insert(F.callBank)
        let recorder = StreamRecorder(manager.taskUpdates())
        defer { recorder.cancel() }

        let first = await recorder.waitForValues(1).first
        XCTAssertEqual(first, [F.callBank])
    }

    func test_BT_taskUpdates_equalConsecutiveValuesDropped() async throws {
        // Given a subscriber after "Call bank" was stored; When it is updated with identical values, then edited;
        // Then no consecutive duplicates are emitted: [Call bank], [edited].
        let (manager, _) = makeInMemory()
        try await manager.insert(F.callBank)
        let recorder = StreamRecorder(manager.taskUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await manager.update(F.callBank)
        var edited = F.callBank
        edited.effort = F.effort(4)
        try await manager.update(edited)
        let values = await recorder.waitForValues(2)
        _ = await waitUntil(timeout: .milliseconds(200)) { false }

        XCTAssertEqual(recorder.values, [[F.callBank], [edited]])
        XCTAssertEqual(values.first, [F.callBank])
    }

    // MARK: Defensive mapping (BT TSD 3)

    func test_BT_unmappableRecords_areSkipped_notCrashing() async throws {
        // Given a valid task plus raw records with an unknown kind, effort 0, effort 11, no bucket, and an invalid day key;
        // When read; Then only the valid task is returned.
        let (manager, persistence) = makeInMemory()
        try await manager.insert(F.callBank)
        let context = ModelContext(try persistence.container())
        func addRecord(_ configure: (TaskRecord) -> Void) {
            let record = TaskRecord()
            record.title = "Broken"
            record.effortPoints = 1
            record.deadlineKindRaw = "someday"
            record.bucketID = F.work.id.rawValue
            record.createdAt = Fixtures.utc(2030, 1, 1)
            configure(record)
            context.insert(record)
        }
        addRecord { $0.deadlineKindRaw = "urgent" }
        addRecord { $0.effortPoints = 0 }
        addRecord { $0.effortPoints = 11 }
        addRecord { $0.bucketID = nil }
        addRecord { $0.deadlineKindRaw = "firm"; $0.deadlineDayKey = 20300231 }
        try context.save()

        let all = try await manager.tasks()
        let inWork = try await manager.tasks(inBucket: F.work.id)
        XCTAssertEqual(all, [F.callBank])
        XCTAssertEqual(inWork, [F.callBank])
    }

    // MARK: Errors

    func test_BT_storeCannotOpen_readsAndWritesThrowLoadFailed() async {
        // Given a persistence service whose store cannot open; When reading or inserting; Then PersistenceError.loadFailed.
        let manager = SwiftDataTaskManager(persistence: UnopenableStoreForTasks())
        do {
            _ = try await manager.tasks()
            XCTFail("expected loadFailed")
        } catch {
            XCTAssertEqual(error as? PersistenceError, .loadFailed)
        }
        do {
            try await manager.insert(F.callBank)
            XCTFail("expected loadFailed")
        } catch {
            XCTAssertEqual(error as? PersistenceError, .loadFailed)
        }
    }

    // MARK: Relaunch (AC-14, AC-19)

    func test_BT_AC14_AC19_editedTask_survivesRelaunch_onDisk() async throws {
        // Given a first launch inserts "Call bank" and "Book dentist", then edits "Call bank" to 3h Soft due Wed 16 Jan;
        // When the app relaunches (a NEW service and manager over the same file);
        // Then both tasks read back with the edits.
        let storeURL = try makeStoreURL()
        var edited = F.callBank
        edited.effort = F.effort(3)
        edited.deadline = .soft(F.wed16Jan)
        do {
            let first = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
            try await first.insert(F.callBank)
            try await first.insert(F.bookDentist)
            try await first.update(edited)
        }

        let relaunched = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
        let all = try await relaunched.tasks()
        let read = try await relaunched.task(F.callBank.id)

        XCTAssertEqual(Set(all), [edited, F.bookDentist])
        XCTAssertEqual(read, edited)
    }

    func test_BT_AC11_AC19_somedayChange_survivesRelaunch_onDisk() async throws {
        // Given "Call bank" Firm due Thu 10 Jan was changed to Someday and saved; When relaunched; Then it is still Someday.
        let storeURL = try makeStoreURL()
        var someday = F.callBank
        someday.deadline = .someday
        do {
            let first = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
            try await first.insert(F.callBank)
            try await first.update(someday)
        }

        let relaunched = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
        let read = try await relaunched.task(F.callBank.id)
        XCTAssertEqual(read?.deadline, .someday)
    }
}
