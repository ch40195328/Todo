import Foundation
import XCTest
@testable import ToDoSprint

/// Developer checks for Track 2 (not the test-engineer's suite): `TaskDraftPolicy` and
/// `TaskOrderingPolicy.bucketOrder`.
final class TaskPoliciesDevTests: XCTestCase {
    private let today = CalendarDay(year: 2030, month: 1, day: 3)
    private let bucket = BucketID(rawValue: UUID())

    private func draft(_ title: String, _ kind: DeadlineKind, _ day: CalendarDay?) -> TaskDraft {
        TaskDraft(title: title, effort: .default, deadlineKind: kind, deadlineDay: day, bucketID: bucket)
    }

    func testTrimsTitleAndDropsSomedayDay() throws {
        let fields = try TaskDraftPolicy.validate(
            draft: draft("  Call bank \n", .someday, today), today: today, knownBucketIDs: [bucket]
        ).get()
        XCTAssertEqual(fields.title, "Call bank")
        XCTAssertEqual(fields.deadline, .someday)
    }

    func testCollectsEveryIssue() {
        let result = TaskDraftPolicy.validate(
            draft: draft("   ", .firm, today.adding(days: -1)), today: today, knownBucketIDs: []
        )
        XCTAssertEqual(result, .failure(TaskValidationError(issues: [.titleEmpty, .deadlineDateInPast, .bucketRequired])))
    }

    func testTodayIsAllowedAndMissingDateIsRequired() {
        XCTAssertEqual(
            try TaskDraftPolicy.validate(draft: draft("A", .soft, today), today: today, knownBucketIDs: [bucket]).get().deadline,
            .soft(today)
        )
        XCTAssertEqual(
            TaskDraftPolicy.validate(draft: draft("A", .firm, nil), today: today, knownBucketIDs: [bucket]),
            .failure(TaskValidationError(issues: [.deadlineDateRequired]))
        )
    }

    func testTitleLimitCountsAfterTrimming() {
        let limit = String(repeating: "a", count: Task.maxTitleLength)
        XCTAssertEqual(TaskDraftPolicy.validateTitle(" \(limit) "), .success(limit))
        XCTAssertEqual(TaskDraftPolicy.validateTitle(limit + "b"),
                       .failure(TaskValidationError(issues: [.titleTooLong(limit: 120)])))
    }

    func testBucketOrderDeadlineThenCreatedSomedayLast() {
        func make(_ deadline: Deadline, _ seconds: TimeInterval) -> Task {
            Task(id: TaskID(rawValue: UUID()), title: "t", effort: .default, deadline: deadline,
                 bucketID: bucket, createdAt: Date(timeIntervalSince1970: seconds))
        }
        let someday = make(.someday, 0)
        let lateFirm = make(.firm(today.adding(days: 5)), 1)
        let soonSoftNewer = make(.soft(today), 3)
        let soonFirmOlder = make(.firm(today), 2)
        XCTAssertEqual(
            TaskOrderingPolicy.bucketOrder([someday, lateFirm, soonSoftNewer, soonFirmOlder]).map(\.id),
            [soonFirmOlder, soonSoftNewer, lateFirm, someday].map(\.id)
        )
    }
}
