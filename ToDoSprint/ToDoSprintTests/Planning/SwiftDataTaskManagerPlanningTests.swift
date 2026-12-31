import Foundation
import SwiftData
import XCTest
@testable import ToDoSprint

/// `SwiftDataTaskManager` with `Task.planningMemory` (PL TSD 4; BT TSD 3 `planningSkippedDayKeys`,
/// `planningAcceptedDayKeys`, yyyymmdd): in-memory SwiftData, plus one real relaunch on an on-disk
/// temporary store (PL AC-17; PL 3.7 "skips are kept").
@MainActor
final class SwiftDataTaskManagerPlanningTests: XCTestCase {

    private typealias P = PlanningFixtures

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
            .appendingPathComponent("TodoSprintPlanningTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: directory)
        }
        return directory.appendingPathComponent("TodoSprint.store")
    }

    func test_PL_planningMemory_insertRoundTrips_storedAsDayKeys() async throws {
        // Given an empty store;
        // When Tax return is inserted with skipped {Sun 13 Jan, Sun 27 Jan} and accepted {Sun 10 Feb};
        // Then it reads back equal, memory included, and the record holds the yyyymmdd keys.
        let (manager, persistence) = makeInMemory()
        let task = P.with(P.taxReturn, skipped: [P.s2Start, P.s3Start], accepted: [P.s4Start])

        try await manager.insert(task)

        let readBack = try await manager.task(task.id)
        XCTAssertEqual(readBack, task)
        let record = try records(persistence).first { $0.id == task.id.rawValue }
        XCTAssertEqual(Set(record?.planningSkippedDayKeys ?? []), [20300113, 20300127])
        XCTAssertEqual(record?.planningAcceptedDayKeys, [20300210])
    }

    func test_PL_AC6_AC7_planningMemory_updateRoundTrips_skipThenAcceptThenUndo() async throws {
        // Given Tax return and Renew passport stored with empty memory;
        // When Renew passport is updated with a skip for sprint 2, and Tax return with membership and an accept
        // for sprint 2, then Tax return is updated back (undo of the accept);
        // Then each read returns exactly what was written.
        let (manager, _) = makeInMemory()
        try await manager.insert(P.taxReturn)
        try await manager.insert(P.renewPassport)

        let skipped = P.with(P.renewPassport, skipped: [P.s2Start])
        try await manager.update(skipped)
        let readSkipped = try await manager.task(P.renewPassport.id)
        XCTAssertEqual(readSkipped, skipped)

        let accepted = P.with(P.with(P.taxReturn, accepted: [P.s2Start]), membership: P.member(P.s2Start))
        try await manager.update(accepted)
        let readAccepted = try await manager.task(P.taxReturn.id)
        XCTAssertEqual(readAccepted, accepted)

        try await manager.update(P.taxReturn)
        let readUndone = try await manager.task(P.taxReturn.id)
        XCTAssertEqual(readUndone, P.taxReturn)
        XCTAssertEqual(readUndone?.planningMemory, .empty)
    }

    func test_PL_planningMemory_emptyMemory_readsBackEmpty() async throws {
        // Given a task with no planning memory; When inserted and read; Then its memory is `.empty`.
        let (manager, persistence) = makeInMemory()

        try await manager.insert(P.renewPassport)

        let readBack = try await manager.task(P.renewPassport.id)
        XCTAssertEqual(readBack?.planningMemory, .empty)
        let record = try records(persistence).first
        XCTAssertEqual(record?.planningSkippedDayKeys, [])
        XCTAssertEqual(record?.planningAcceptedDayKeys, [])
    }

    func test_PL_planningMemory_restoreAfterDelete_bringsTheMemoryBack() async throws {
        // Given Renew passport skipped for sprint 2, stored, then deleted;
        // When it is restored from its snapshot (undo of the deletion, BT 5.4.2);
        // Then it reads back with its skip mark.
        let (manager, _) = makeInMemory()
        let skipped = P.with(P.renewPassport, skipped: [P.s2Start])
        try await manager.insert(skipped)
        try await manager.delete([skipped.id])

        try await manager.restore([skipped])

        let readBack = try await manager.task(skipped.id)
        XCTAssertEqual(readBack, skipped)
    }

    func test_PL_AC17_onDiskRelaunch_acceptedMembershipAndSkips_survive() async throws {
        // Given, in a first launch over an on-disk store, Tax return accepted into sprint 2 (membership and mark)
        // and Renew passport skipped for sprint 2;
        // When a NEW persistence service and manager open the same file (a relaunch);
        // Then both tasks read back exactly, membership and planning memory included.
        let storeURL = try makeStoreURL()
        let accepted = P.with(P.with(P.taxReturn, accepted: [P.s2Start]), membership: P.member(P.s2Start))
        let skipped = P.with(P.renewPassport, skipped: [P.s2Start])
        do {
            let first = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
            try await first.insert(P.taxReturn)
            try await first.insert(P.renewPassport)
            try await first.update(accepted)
            try await first.update(skipped)
        }

        let relaunched = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
        let stored = try await relaunched.tasks()

        XCTAssertEqual(Set(stored), [accepted, skipped])
    }
}
