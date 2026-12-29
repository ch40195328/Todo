import Foundation
import XCTest
@testable import ToDoSprint

/// Developer checks for Track 2 (not the test-engineer's suite): the task manager round trip and
/// stream on an in-memory store, and the record mapping rules of BT TSD 3.
@MainActor
final class SwiftDataTaskManagerDevTests: XCTestCase {
    private let bucketID = BucketID(rawValue: UUID())

    private func task(_ title: String, deadline: Deadline, createdAt seconds: TimeInterval) -> Task {
        Task(id: TaskID(rawValue: UUID()), title: title, effort: Effort(points: 3) ?? .default,
             deadline: deadline, bucketID: bucketID, createdAt: Date(timeIntervalSince1970: seconds))
    }

    func testInsertUpdateDeleteRoundTrip() async throws {
        let manager = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(inMemory: true))
        var firm = task("Call bank", deadline: .firm(CalendarDay(year: 2030, month: 1, day: 10)), createdAt: 1)
        let someday = task("Book dentist", deadline: .someday, createdAt: 2)
        try await manager.insert(firm)
        try await manager.insert(someday)
        let stored = try await manager.tasks()
        XCTAssertEqual(stored, [firm, someday])

        firm.deadline = .someday
        try await manager.update(firm)
        let reloaded = try await manager.task(firm.id)
        XCTAssertEqual(reloaded?.deadline, .someday)

        try await manager.delete([someday.id])
        let remaining = try await manager.tasks(inBucket: bucketID)
        XCTAssertEqual(remaining.map(\.id), [firm.id])
    }

    func testUpdateOfUnknownTaskThrowsTaskNotFound() async {
        let manager = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(inMemory: true))
        do {
            try await manager.update(task("Ghost", deadline: .someday, createdAt: 1))
            XCTFail("Expected taskNotFound")
        } catch {
            XCTAssertEqual(error as? TaskActionError, .taskNotFound)
        }
    }

    func testStreamEmitsCurrentValueThenAfterAWrite() async throws {
        let manager = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(inMemory: true))
        let recorder = StreamRecorder(manager.taskUpdates())
        _ = await recorder.waitForValues(1)
        let new = task("Call bank", deadline: .someday, createdAt: 1)
        try await manager.insert(new)
        let values = await recorder.waitForValues(2)
        XCTAssertEqual(values, [[], [new]])
        recorder.cancel()
    }

    func testMapperSkipsUnreadableRecordsAndStoresNoDayForSomeday() {
        let record = TaskRecord()
        record.bucketID = UUID()
        record.deadlineKindRaw = "firm"
        record.deadlineDayKey = 20300231
        XCTAssertNil(TaskRecordMapper.task(from: record), "31 February is not a day")
        record.deadlineDayKey = 20300110
        XCTAssertEqual(TaskRecordMapper.task(from: record)?.deadline, .firm(CalendarDay(year: 2030, month: 1, day: 10)))
        record.effortPoints = 11
        XCTAssertNil(TaskRecordMapper.task(from: record))

        let someday = task("Book dentist", deadline: .someday, createdAt: 1)
        TaskRecordMapper.write(someday, to: record)
        XCTAssertNil(record.deadlineDayKey)
        XCTAssertEqual(record.deadlineKindRaw, "someday")
    }
}
