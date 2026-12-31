import Foundation
import SwiftData
import XCTest
@testable import ToDoSprint

/// SwiftDataTaskManager with `Task.expiredOn` (EX TSD 3; BT TSD 3 `expiredDayKey`): in-memory SwiftData,
/// plus one real relaunch on an on-disk temporary store (EX AC-19). Day keys are yyyymmdd.
@MainActor
final class SwiftDataTaskManagerExpiredTests: XCTestCase {

    private typealias X = ExpiredFixtures
    private typealias F = TasksFixtures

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
            .appendingPathComponent("TodoSprintExpiredTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: directory)
        }
        return directory.appendingPathComponent("TodoSprint.store")
    }

    // MARK: Round trip (AC-19, AC-6)

    func test_EX_AC6_AC19_expiredOn_roundTrips_andIsStoredAsADayKey() async throws {
        // Given an empty store; When expired Submit expenses (Firm, Mon 7 Jan) and Pay invoice (Soft) are inserted;
        // Then they read back equal, expiredOn included, and the record holds expiredDayKey 20300107.
        let (manager, persistence) = makeInMemory()

        try await manager.insert(X.submitExpenses)
        try await manager.insert(X.payInvoice)

        let stored = try await manager.tasks()
        XCTAssertEqual(Set(stored), [X.submitExpenses, X.payInvoice])
        let readBack = try await manager.task(X.submitExpenses.id)?.expiredOn
        XCTAssertEqual(readBack, X.mon7Jan)
        let record = try records(persistence).first { $0.id == X.submitExpenses.id.rawValue }
        XCTAssertEqual(record?.expiredDayKey, 20300107)
    }

    func test_EX_AC9_updateWithExpiredOnNil_clearsTheStoredKey() async throws {
        // Given expired Submit expenses is stored; When it is updated as extended (Firm Wed 16 Jan, expiredOn nil);
        // Then it reads back with expiredOn nil and the record's expiredDayKey is nil.
        let (manager, persistence) = makeInMemory()
        try await manager.insert(X.submitExpenses)
        var extended = X.submitExpenses
        extended.deadline = .firm(X.wed16Jan)
        extended.expiredOn = nil

        try await manager.update(extended)

        let readBack = try await manager.task(X.submitExpenses.id)
        XCTAssertEqual(readBack, extended)
        XCTAssertNil(try records(persistence).first?.expiredDayKey)
    }

    func test_EX_expiredOn_setByAnUpdate_isStored() async throws {
        // Given open Call dentist is stored; When it is updated with expiredOn Thu 10 Jan (the move into Expired);
        // Then it reads back in Expired.
        let (manager, _) = makeInMemory()
        try await manager.insert(X.callDentist)
        var moved = X.callDentist
        moved.expiredOn = X.tomorrow

        try await manager.update(moved)

        let readBack = try await manager.task(X.callDentist.id)
        XCTAssertEqual(readBack, moved)
    }

    func test_EX_AC12_AC42_restore_keepsExpiredOn() async throws {
        // Given expired Submit expenses was stored then deleted; When it is restored (undo);
        // Then it reads back exactly, expiredOn included.
        let (manager, _) = makeInMemory()
        try await manager.insert(X.submitExpenses)
        try await manager.delete([X.submitExpenses.id])

        try await manager.restore([X.submitExpenses])

        let readBack = try await manager.tasks()
        XCTAssertEqual(readBack, [X.submitExpenses])
    }

    func test_EX_AC41_markedDoneExpiredTask_keepsExpiredOn_andUndoRestoresIt() async throws {
        // Given expired Submit expenses; When it is updated as done (expiredOn kept), then back to the original;
        // Then the done record still carries expiredOn, and the original reads back in Expired.
        let (manager, _) = makeInMemory()
        try await manager.insert(X.submitExpenses)
        var done = X.submitExpenses
        done.status = .done(on: X.today)

        try await manager.update(done)
        let doneReadBack = try await manager.task(X.submitExpenses.id)
        XCTAssertEqual(doneReadBack, done)

        try await manager.update(X.submitExpenses)
        let restoredReadBack = try await manager.task(X.submitExpenses.id)
        XCTAssertEqual(restoredReadBack, X.submitExpenses)
    }

    // MARK: Defensive rule (AC-2; BT TSD 3)

    func test_EX_AC2_somedayRecordWithAnExpiredKey_mapsToNotExpired() async throws {
        // Given a raw Someday record that carries an expiredDayKey (no code path writes this);
        // When read; Then the task maps with expiredOn nil (it is not in Expired).
        let (manager, persistence) = makeInMemory()
        let context = ModelContext(try persistence.container())
        let record = TaskRecord()
        record.id = F.taskID(40).rawValue
        record.title = "Read book"
        record.effortPoints = 1
        record.deadlineKindRaw = "someday"
        record.bucketID = F.home.id.rawValue
        record.expiredDayKey = 20300107
        record.createdAt = Fixtures.utc(2030, 1, 1)
        context.insert(record)
        try context.save()

        let stored = try await manager.tasks()

        XCTAssertEqual(stored.count, 1)
        XCTAssertNil(stored.first?.expiredOn)
        XCTAssertEqual(stored.first?.deadline, .someday)
    }

    // MARK: Relaunch on disk (AC-19)

    func test_EX_AC19_relaunchOnDisk_extendedAndDeletedChangesStay_remainingTasksStillExpired() async throws {
        // Given three expired tasks stored on disk; Submit expenses is then extended (Firm Wed 16 Jan) and
        // Pay invoice deleted;
        // When a NEW persistence service and manager open the same file (the app is closed and reopened);
        // Then Submit expenses reads back extended (not expired), Pay invoice is gone, and Renew insurance is
        // still in Expired with expiredOn Fri 4 Jan.
        let storeURL = try makeStoreURL()
        var extended = X.submitExpenses
        extended.deadline = .firm(X.wed16Jan)
        extended.expiredOn = nil
        do {
            let first = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
            try await first.insert(X.submitExpenses)
            try await first.insert(X.payInvoice)
            try await first.insert(X.renewInsurance)
            try await first.update(extended)
            try await first.delete([X.payInvoice.id])
        }

        let relaunched = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
        let stored = try await relaunched.tasks()

        XCTAssertEqual(Set(stored), [extended, X.renewInsurance])
        XCTAssertEqual(stored.first { $0.id == X.renewInsurance.id }?.expiredOn, X.fri4Jan)
        XCTAssertNil(stored.first { $0.id == X.submitExpenses.id }?.expiredOn)
    }
}
