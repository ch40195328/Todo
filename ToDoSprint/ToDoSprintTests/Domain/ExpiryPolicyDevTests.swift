import Foundation
import XCTest
@testable import ToDoSprint

/// Developer checks for Track B (not the test-engineer's suite): `ExpiryPolicy`, the Firm-first order,
/// the pull guard and the S-10 overdue wording.
final class ExpiryPolicyDevTests: XCTestCase {
    private let today = CalendarDay(year: 2030, month: 1, day: 9)
    private let bucket = BucketID(rawValue: UUID())

    private func task(_ deadline: Deadline, created: TimeInterval = 0) -> Task {
        Task(
            id: TaskID(rawValue: UUID()),
            title: "Submit expenses",
            effort: Effort(points: 2) ?? .default,
            deadline: deadline,
            bucketID: bucket,
            sprintMembership: SprintMembership(sprintStart: CalendarDay(year: 2029, month: 12, day: 30), carriedCount: 2),
            createdAt: Date(timeIntervalSince1970: created)
        )
    }

    func testExpireSetsDeadlineDayAndLeavesTheSprint() {
        let due = CalendarDay(year: 2030, month: 1, day: 7)
        let expired = ExpiryPolicy.expire(task(.firm(due)), today: today)
        XCTAssertEqual(expired.expiredOn, due)
        XCTAssertNil(expired.sprintMembership)
        XCTAssertEqual(expired.status, .open)
        XCTAssertEqual(ExpiryPolicy.expire(expired, today: today.adding(days: 5)), expired)
    }

    func testSomedayDoneAndDueTodayNeverExpire() {
        XCTAssertNil(ExpiryPolicy.expire(task(.someday), today: today).expiredOn)
        XCTAssertNil(ExpiryPolicy.expire(task(.soft(today)), today: today).expiredOn)
        var done = task(.firm(today.adding(days: -3)))
        done.status = .done(on: today)
        XCTAssertNil(ExpiryPolicy.expire(done, today: today).expiredOn)
    }

    func testExtendResolvesDatesFromToday() throws {
        let expired = ExpiryPolicy.expire(task(.firm(CalendarDay(year: 2030, month: 1, day: 7))), today: today)
        let week = try ExpiryPolicy.extend(expired, request: .dated(.soft, .plusOneWeek), today: today).get()
        XCTAssertEqual(week.deadline, .soft(CalendarDay(year: 2030, month: 1, day: 16)))
        XCTAssertNil(week.expiredOn)
        XCTAssertEqual(try ExpiryPolicy.extend(expired, request: .someday, today: today).get().deadline, .someday)
        XCTAssertEqual(
            ExpiryPolicy.extend(expired, request: .dated(.firm, .chosen(today.adding(days: -1))), today: today),
            .failure(.dateInPast)
        )
        XCTAssertEqual(ExpiryPolicy.extend(week, request: .someday, today: today), .failure(.notExpired))
    }

    func testOverdueAgeAfterClockSetBack() {
        let expired = ExpiryPolicy.expire(task(.firm(CalendarDay(year: 2030, month: 1, day: 7))), today: today)
        XCTAssertEqual(ExpiryPolicy.overdueAge(expired, today: today), .days(2))
        XCTAssertEqual(ExpiryPolicy.overdueAge(expired, today: CalendarDay(year: 2030, month: 1, day: 7)), .notCounted)
        XCTAssertNil(ExpiryPolicy.overdueAge(task(.someday), today: today))
    }

    func testFirmBeforeSoftOnTheSameDayThenOldest() {
        let day = CalendarDay(year: 2030, month: 1, day: 7)
        let soft = task(.soft(day), created: 1)
        let firm = task(.firm(day), created: 2)
        let earlier = task(.soft(day.adding(days: -4)), created: 3)
        XCTAssertEqual(TaskOrderingPolicy.deadlineOrderFirmFirst([soft, firm, earlier]).map(\.id), [earlier.id, firm.id, soft.id])
    }

    func testExpiredTaskCannotBePulled() {
        let expired = ExpiryPolicy.expire(task(.firm(today.adding(days: -1))), today: today)
        let schedule = SprintSchedule(
            firstSprintStart: CalendarDay(year: 2029, month: 12, day: 30),
            currentSprint: Sprint(start: CalendarDay(year: 2029, month: 12, day: 30), length: .default),
            nextLength: .default,
            previousSprintStart: nil,
            evaluatedThrough: today
        )
        XCTAssertEqual(
            SprintMembershipPolicy.pull(task: expired, placement: .none, slot: .thisSprint, schedule: schedule),
            .failure(.expiredCannotBePulled)
        )
    }

    func testOverdueWording() {
        let locale = Locale(identifier: "en_GB")
        let day = CalendarDay(year: 2030, month: 1, day: 7)
        XCTAssertEqual(ExpiredTaskRowDisplayMapper.overdueText(.days(1), deadlineDay: day, locale: locale), "Due yesterday")
        XCTAssertEqual(ExpiredTaskRowDisplayMapper.overdueText(.days(3), deadlineDay: day, locale: locale), "Due 3 days ago")
        XCTAssertEqual(ExpiredTaskRowDisplayMapper.overdueText(.notCounted, deadlineDay: day, locale: locale), "Due Mon 7 Jan")
    }
}
