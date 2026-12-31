import Foundation
import XCTest
@testable import ToDoSprint

/// EffortPolicy (BT TSD 6.3) and the Effort entity limits (AC-8). 1 point is about 1 hour.
final class EffortPolicyTests: XCTestCase {

    func test_BT_AC8_hours_equalPoints_1to10() {
        // Given every allowed effort 1...10; When hours(for:) runs; Then hours == points (1 point is about 1 hour).
        for points in 1...10 {
            XCTAssertEqual(EffortPolicy.hours(for: TasksFixtures.effort(points)), points, "points \(points)")
        }
    }

    func test_BT_AC8_isOpenEnded_onlyFor10() {
        // Given every allowed effort; Then only 10 is open-ended (shown "10h+").
        for points in 1...9 {
            XCTAssertFalse(EffortPolicy.isOpenEnded(TasksFixtures.effort(points)), "points \(points)")
        }
        XCTAssertTrue(EffortPolicy.isOpenEnded(TasksFixtures.effort(10)))
        XCTAssertEqual(Effort.openEndedPoints, 10)
    }

    func test_BT_AC8_effort_onlyWholeValues1to10_defaultIs1() {
        // Given candidate points; Then only 1...10 make an Effort, and the default is 1 (AC-6).
        for points in [-1, 0, 11, 100] {
            XCTAssertNil(Effort(points: points), "points \(points) must be rejected")
        }
        for points in 1...10 {
            XCTAssertEqual(Effort(points: points)?.points, points)
        }
        XCTAssertEqual(Effort.allowedPoints, 1...10)
        XCTAssertEqual(Effort.default.points, 1)
    }
}
