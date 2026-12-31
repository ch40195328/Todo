import Foundation
import XCTest
@testable import ToDoSprint

/// Developer checks for Track A's pure rules (SP TSD 6.1 advance, 6.2 normalize). Not the
/// test-engineer's suite.
final class DayEvaluationPolicyDevTests: XCTestCase {
    private let sprintOne = Fixtures.scheduleSprintOne(evaluatedThrough: Fixtures.sprintOneStart)

    func test_advance_insideSprint_keepsSprint_raisesEvaluatedThrough() {
        let advanced = SprintWindowPolicy.advance(sprintOne, today: Fixtures.day(2030, 1, 5))
        XCTAssertEqual(advanced.currentSprint, sprintOne.currentSprint)
        XCTAssertEqual(advanced.evaluatedThrough, Fixtures.day(2030, 1, 5))
        XCTAssertNil(advanced.previousSprintStart)
    }

    func test_advance_clockSetBack_neverMovesBack() {
        let later = SprintWindowPolicy.advance(sprintOne, today: Fixtures.day(2030, 1, 5))
        let back = SprintWindowPolicy.advance(later, today: Fixtures.day(2029, 12, 1))
        XCTAssertEqual(back, later)
        XCTAssertEqual(SprintWindowPolicy.position(of: back.currentSprint, today: Fixtures.day(2029, 12, 1)).dayNumber, 1)
    }

    func test_advance_dayAfterLastDay_nextSprint_previousRecorded() {
        let advanced = SprintWindowPolicy.advance(sprintOne, today: Fixtures.sprintTwoStart)
        XCTAssertEqual(advanced.currentSprint.start, Fixtures.sprintTwoStart)
        XCTAssertEqual(advanced.previousSprintStart, Fixtures.sprintOneStart)
        XCTAssertFalse(advanced.isFirstSprint)
    }

    func test_advance_severalMissed_sprintContainsToday_withNextLength() {
        let schedule = SprintSchedule(firstSprintStart: Fixtures.sprintOneStart, currentSprint: Fixtures.twoWeekSprintOne(),
                                      nextLength: Fixtures.weeks(1), previousSprintStart: nil,
                                      evaluatedThrough: Fixtures.sprintOneStart)
        // Next sprints: 13 Jan, 20 Jan, 27 Jan (1 week each); 29 Jan is in the 27 Jan sprint.
        let advanced = SprintWindowPolicy.advance(schedule, today: Fixtures.day(2030, 1, 29))
        XCTAssertEqual(advanced.currentSprint.start, Fixtures.day(2030, 1, 27))
        XCTAssertEqual(advanced.currentSprint.length, Fixtures.weeks(1))
        XCTAssertEqual(advanced.previousSprintStart, Fixtures.sprintOneStart)
        XCTAssertEqual(advanced.evaluatedThrough, Fixtures.day(2030, 1, 29))
    }

    func test_normalize_rows() {
        let rolled = SprintWindowPolicy.advance(sprintOne, today: Fixtures.sprintTwoStart)
        let unfinished = task(start: Fixtures.sprintOneStart, carried: 1)
        let passedNext = task(start: Fixtures.sprintTwoStart.adding(days: -7), carried: 2)
        var done = task(start: Fixtures.sprintOneStart, carried: 0)
        done.status = .done(on: Fixtures.sprintOneLastDay)
        let none = task(start: nil, carried: 0)

        XCTAssertEqual(SprintRolloverPolicy.normalize(unfinished, schedule: rolled).sprintMembership,
                       SprintMembership(sprintStart: Fixtures.sprintTwoStart, carriedCount: 2))
        XCTAssertEqual(SprintRolloverPolicy.normalize(passedNext, schedule: rolled).sprintMembership,
                       SprintMembership(sprintStart: Fixtures.sprintTwoStart, carriedCount: 2))
        XCTAssertEqual(SprintRolloverPolicy.normalize(done, schedule: rolled), done)
        XCTAssertEqual(SprintRolloverPolicy.normalize(none, schedule: rolled), none)
        let once = SprintRolloverPolicy.normalize(unfinished, schedule: rolled)
        XCTAssertEqual(SprintRolloverPolicy.normalize(once, schedule: rolled), once)
    }

    private func task(start: CalendarDay?, carried: Int) -> Task {
        Task(id: TaskID(rawValue: UUID()), title: "Call bank", effort: Effort(points: 2)!, deadline: .someday,
             bucketID: BucketID(rawValue: UUID()),
             sprintMembership: start.map { SprintMembership(sprintStart: $0, carriedCount: carried) },
             createdAt: Date(timeIntervalSince1970: 0))
    }
}
