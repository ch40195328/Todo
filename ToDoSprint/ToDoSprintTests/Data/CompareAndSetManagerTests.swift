import Foundation
import SwiftData
import XCTest
@testable import ToDoSprint

/// Compare-and-set writes for the day evaluation (SP TSD 4.3, 4.4, 9.3) on in-memory SwiftData, plus one
/// real relaunch on an on-disk temporary store: `SwiftDataSprintManager.replaceSchedule(expected:with:)` and
/// `SwiftDataTaskManager.replaceIfUnchanged(_:)`.
@MainActor
final class CompareAndSetManagerTests: XCTestCase {
    private typealias F = RolloverFixtures
    private typealias T = DayEvaluationTasks

    private func makeStoreURL() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("TodoSprintTrackATests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: directory)
        }
        return directory.appendingPathComponent("TodoSprint.store")
    }

    private func scheduleRecordCount(_ persistence: SwiftDataPersistenceService) throws -> Int {
        let context = ModelContext(try persistence.container())
        return try context.fetch(FetchDescriptor<SprintScheduleRecord>()).count
    }

    private func taskRecordCount(_ persistence: SwiftDataPersistenceService) throws -> Int {
        let context = ModelContext(try persistence.container())
        return try context.fetch(FetchDescriptor<TaskRecord>()).count
    }

    // MARK: SwiftDataSprintManager.replaceSchedule (AC-10, AC-41)

    func test_SP_AC10_replaceSchedule_storedEqualsExpected_writesAndReturnsTrue() async throws {
        // Given sprint 1 stored; When replaceSchedule(expected: sprint 1, with: sprint 2) runs;
        // Then it returns true, sprint 2 is read back, and there is still exactly one schedule record.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        let manager = SwiftDataSprintManager(persistence: persistence)
        let sprint1 = F.inSprint1(evaluatedThrough: F.s1Last)
        _ = try await manager.startFirstSprint(sprint1)

        let written = try await manager.replaceSchedule(expected: sprint1, with: F.inSprint2(evaluatedThrough: F.s2Start))

        XCTAssertTrue(written)
        let stored = try await manager.schedule()
        XCTAssertEqual(stored, F.inSprint2(evaluatedThrough: F.s2Start))
        XCTAssertEqual(try scheduleRecordCount(persistence), 1)
    }

    func test_SP_AC10_replaceSchedule_storedDiffers_returnsFalse_writesNothing() async throws {
        // Given sprint 1 stored with next length 3 weeks (changed elsewhere);
        // When replaceSchedule expects the 2-week version; Then it returns false and the stored schedule is unchanged.
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))
        let changedElsewhere = F.inSprint1(evaluatedThrough: F.s1Last, nextLength: F.threeWeeks)
        _ = try await manager.startFirstSprint(changedElsewhere)

        let written = try await manager.replaceSchedule(expected: F.inSprint1(evaluatedThrough: F.s1Last),
                                                         with: F.inSprint2(evaluatedThrough: F.s2Start))

        XCTAssertFalse(written)
        let stored = try await manager.schedule()
        XCTAssertEqual(stored, changedElsewhere)
    }

    func test_SP_AC10_replaceSchedule_noScheduleStored_returnsFalse_insertsNothing() async throws {
        // Given no schedule (before onboarding); When replaceSchedule runs; Then false, and still no schedule record.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        let manager = SwiftDataSprintManager(persistence: persistence)

        let written = try await manager.replaceSchedule(expected: F.inSprint1(evaluatedThrough: F.s1Last),
                                                         with: F.inSprint2(evaluatedThrough: F.s2Start))

        XCTAssertFalse(written)
        let stored = try await manager.schedule()
        XCTAssertNil(stored)
        XCTAssertEqual(try scheduleRecordCount(persistence), 0)
    }

    func test_SP_AC10_replaceSchedule_emitsNewScheduleOnce_lostCompareEmitsNothing() async throws {
        // Given a subscriber to scheduleUpdates() with sprint 1 stored;
        // When a compare-and-set wins; Then sprint 2 is emitted once.
        // When a second one loses (stale expected); Then nothing more is emitted.
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))
        let sprint1 = F.inSprint1(evaluatedThrough: F.s1Last)
        _ = try await manager.startFirstSprint(sprint1)
        let recorder = StreamRecorder(manager.scheduleUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        _ = try await manager.replaceSchedule(expected: sprint1, with: F.inSprint2(evaluatedThrough: F.s2Start))
        _ = await recorder.waitForValues(2)
        _ = try await manager.replaceSchedule(expected: sprint1, with: F.inSprint3AfterMissingSprint2(evaluatedThrough: F.s3Start))
        let values = await recorder.waitForValues(3, timeout: .milliseconds(300))

        XCTAssertEqual(values, [sprint1, F.inSprint2(evaluatedThrough: F.s2Start)])
    }

    // MARK: SwiftDataTaskManager.replaceIfUnchanged (AC-40, AC-41)

    func test_SP_AC41_replaceIfUnchanged_writesUnchanged_skipsEdited() async throws {
        // Given "Call bank" and "Fix bike" stored in sprint 1;
        // When replacements carry both, but "Fix bike"'s expected value is stale (a different title);
        // Then "Call bank" is carried, "Fix bike" is left as stored, and the skipped IDs are {Fix bike}.
        let manager = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(inMemory: true))
        try await manager.insert(T.callBank)
        try await manager.insert(T.fixBike)
        var staleFixBike = T.fixBike
        staleFixBike.title = "Fix the bike"
        let carriedCallBank = F.with(T.callBank, membership: F.membership(F.s2Start, carried: 1))

        let skipped = try await manager.replaceIfUnchanged([
            TaskReplacement(expected: T.callBank, updated: carriedCallBank),
            TaskReplacement(expected: staleFixBike, updated: F.with(staleFixBike, membership: F.membership(F.s2Start, carried: 3))),
        ])

        XCTAssertEqual(skipped, [T.fixBike.id])
        let callBank = try await manager.task(T.callBank.id)
        let fixBike = try await manager.task(T.fixBike.id)
        XCTAssertEqual(callBank, carriedCallBank)
        XCTAssertEqual(fixBike, T.fixBike)
    }

    func test_SP_AC41_replaceIfUnchanged_missingTask_skipped_notInserted() async throws {
        // Given "Call bank" is not stored (deleted); When a replacement for it runs;
        // Then it is skipped and no record is created.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        let manager = SwiftDataTaskManager(persistence: persistence)

        let skipped = try await manager.replaceIfUnchanged([
            TaskReplacement(expected: T.callBank, updated: F.with(T.callBank, membership: F.membership(F.s2Start, carried: 1))),
        ])

        XCTAssertEqual(skipped, [T.callBank.id])
        XCTAssertEqual(try taskRecordCount(persistence), 0)
    }

    func test_SP_AC41_replaceIfUnchanged_oneSave_oneEmissionForTheBatch() async throws {
        // Given three tasks in sprint 1 and a subscriber to taskUpdates();
        // When one batch carries all three; Then exactly one new value is emitted, holding all three carried.
        let manager = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(inMemory: true))
        let tasks = [T.callBank, T.fixBike, F.task(8, title: "Send invoice", membership: F.membership(F.s1Start))]
        for task in tasks { try await manager.insert(task) }
        let recorder = StreamRecorder(manager.taskUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)
        let carried = tasks.map { task in
            F.with(task, membership: F.membership(F.s2Start, carried: (task.sprintMembership?.carriedCount ?? 0) + 1))
        }

        let skipped = try await manager.replaceIfUnchanged(zip(tasks, carried).map { TaskReplacement(expected: $0, updated: $1) })
        let values = await recorder.waitForValues(3, timeout: .milliseconds(400))

        XCTAssertEqual(skipped, [])
        XCTAssertEqual(values.count, 2, "one save must emit once, got \(values.count - 1) emissions")
        XCTAssertEqual(values.last.map(Set.init), Set(carried))
    }

    func test_SP_AC41_replaceIfUnchanged_emptyBatch_writesNothing() async throws {
        // Given a subscriber; When an empty batch runs; Then nothing is skipped and nothing is emitted.
        let manager = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(inMemory: true))
        try await manager.insert(T.callBank)
        let recorder = StreamRecorder(manager.taskUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        let skipped = try await manager.replaceIfUnchanged([])
        let values = await recorder.waitForValues(2, timeout: .milliseconds(300))

        XCTAssertEqual(skipped, [])
        XCTAssertEqual(values.count, 1)
    }

    func test_SP_AC49_replaceIfUnchanged_nilMembership_readsBackInNoSprint() async throws {
        // Given "Fix bike" carried twice; When a replacement clears its membership (as an expiry does);
        // Then it reads back in no sprint (count gone with the membership).
        let manager = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(inMemory: true))
        try await manager.insert(T.fixBike)

        _ = try await manager.replaceIfUnchanged([TaskReplacement(expected: T.fixBike, updated: F.with(T.fixBike, membership: nil))])

        let stored = try await manager.task(T.fixBike.id)
        XCTAssertNil(stored?.sprintMembership)
    }

    // MARK: On-disk relaunch (AC-28 for rollover data)

    func test_SP_AC41_onDiskRelaunch_replacedScheduleAndCarriedTask_readBack() async throws {
        // Given a store file where sprint 1 and "Call bank" were written, then replaced by sprint 2 and the carried task;
        // When a NEW persistence service and NEW managers open the same file (a relaunch);
        // Then sprint 2 and "Call bank" carried once (Sun 13 Jan, count 1) are read back.
        let storeURL = try makeStoreURL()
        do {
            let persistence = SwiftDataPersistenceService(storeURL: storeURL)
            let sprints = SwiftDataSprintManager(persistence: persistence)
            let tasks = SwiftDataTaskManager(persistence: persistence)
            let sprint1 = F.inSprint1(evaluatedThrough: F.s1Last)
            _ = try await sprints.startFirstSprint(sprint1)
            try await tasks.insert(T.callBank)
            let written = try await sprints.replaceSchedule(expected: sprint1, with: F.inSprint2(evaluatedThrough: F.s2Start))
            XCTAssertTrue(written)
            let skipped = try await tasks.replaceIfUnchanged([
                TaskReplacement(expected: T.callBank, updated: F.with(T.callBank, membership: F.membership(F.s2Start, carried: 1))),
            ])
            XCTAssertEqual(skipped, [])
        }

        let relaunched = SwiftDataPersistenceService(storeURL: storeURL)
        let schedule = try await SwiftDataSprintManager(persistence: relaunched).schedule()
        let task = try await SwiftDataTaskManager(persistence: relaunched).task(T.callBank.id)

        XCTAssertEqual(schedule, F.inSprint2(evaluatedThrough: F.s2Start))
        XCTAssertEqual(task, F.with(T.callBank, membership: F.membership(F.s2Start, carried: 1)))
    }
}
