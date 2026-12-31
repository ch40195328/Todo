import Foundation
import XCTest
@testable import ToDoSprint

/// Developer check: the planning memory survives the record mapping (PL TSD 4, AC-17).
final class TaskRecordMapperPlanningDevTests: XCTestCase {
    private typealias F = RolloverFixtures

    func test_planningMemory_roundTrips() throws {
        var task = F.task(1, title: "Tax return", deadline: .firm(F.day(2030, 1, 16)))
        task.planningMemory = PlanningMemory(skipped: [F.s2Start, F.s3Start], accepted: [F.s2Start])
        let record = TaskRecord()
        TaskRecordMapper.write(task, to: record)
        XCTAssertEqual(record.planningSkippedDayKeys, [20300113, 20300127])
        XCTAssertEqual(record.planningAcceptedDayKeys, [20300113])
        XCTAssertEqual(TaskRecordMapper.task(from: record), task)
    }
}
