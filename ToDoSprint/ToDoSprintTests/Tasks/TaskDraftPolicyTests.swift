import Foundation
import XCTest
@testable import ToDoSprint

/// TaskDraftPolicy (BT TSD 6.2), table-driven. Today is always passed in: Thu 3 Jan 2030.
/// Titles are trimmed of leading and trailing whitespace and line breaks; empty after trimming is
/// `.titleEmpty`; more than 120 characters after trimming is `.titleTooLong(limit: 120)`.
final class TaskDraftPolicyTests: XCTestCase {

    private typealias F = TasksFixtures

    private struct TitleRow {
        let name: String
        let raw: String
        let expected: Result<String, TaskValidationError>
    }

    private struct DraftRow {
        let name: String
        let draft: TaskDraft
        let today: CalendarDay
        let known: Set<BucketID>
        let expected: Result<ValidatedTaskFields, TaskValidationError>
    }

    private static func issues(_ issues: TaskValidationIssue...) -> TaskValidationError {
        TaskValidationError(issues: Set(issues))
    }

    private static func draft(
        title: String = "Call bank",
        effort: Int = 1,
        kind: DeadlineKind = .someday,
        day: CalendarDay? = nil,
        bucket: BucketID? = TasksFixtures.work.id
    ) -> TaskDraft {
        TaskDraft(title: title, effort: TasksFixtures.effort(effort), deadlineKind: kind, deadlineDay: day, bucketID: bucket)
    }

    private static func fields(
        title: String = "Call bank",
        effort: Int = 1,
        deadline: Deadline = .someday,
        bucket: BucketID = TasksFixtures.work.id
    ) -> ValidatedTaskFields {
        ValidatedTaskFields(title: title, effort: TasksFixtures.effort(effort), deadline: deadline, bucketID: bucket)
    }

    private let known: Set<BucketID> = [TasksFixtures.inbox.id, TasksFixtures.work.id, TasksFixtures.home.id]

    // MARK: Title rules (AC-7, AC-23, AC-49)

    func test_BT_AC7_AC23_AC49_validateTitle_table() {
        // Given each raw title; When validateTitle runs; Then the trimmed title or the title issue.
        let rows: [TitleRow] = [
            TitleRow(name: "empty", raw: "", expected: .failure(Self.issues(.titleEmpty))),
            TitleRow(name: "only spaces (AC-7)", raw: "   ", expected: .failure(Self.issues(.titleEmpty))),
            TitleRow(name: "only a line break and spaces", raw: "\n ", expected: .failure(Self.issues(.titleEmpty))),
            TitleRow(name: "tabs and line breaks", raw: "\t\n\t", expected: .failure(Self.issues(.titleEmpty))),
            TitleRow(name: "surrounding spaces trimmed (AC-49)", raw: "  Call bank  ", expected: .success("Call bank")),
            TitleRow(name: "surrounding line breaks trimmed (AC-49)", raw: "\nCall bank\n", expected: .success("Call bank")),
            TitleRow(name: "inner double space kept", raw: "Call  bank", expected: .success("Call  bank")),
            TitleRow(name: "inner line break kept", raw: "Call bank\nabout the loan", expected: .success("Call bank\nabout the loan")),
            TitleRow(name: "single character", raw: "x", expected: .success("x")),
            TitleRow(name: "120 characters accepted (AC-23)", raw: F.title(length: 120), expected: .success(F.title(length: 120))),
            TitleRow(name: "121 characters rejected (AC-23)", raw: F.title(length: 121),
                     expected: .failure(Self.issues(.titleTooLong(limit: 120)))),
            TitleRow(name: "120 characters plus surrounding spaces accepted", raw: "  " + F.title(length: 120) + "  ",
                     expected: .success(F.title(length: 120))),
            TitleRow(name: "121 characters plus surrounding spaces rejected", raw: " " + F.title(length: 121) + " ",
                     expected: .failure(Self.issues(.titleTooLong(limit: 120)))),
            TitleRow(name: "120 emoji are 120 characters", raw: String(repeating: "👍🏽", count: 120),
                     expected: .success(String(repeating: "👍🏽", count: 120))),
            TitleRow(name: "121 emoji are too long", raw: String(repeating: "👍🏽", count: 121),
                     expected: .failure(Self.issues(.titleTooLong(limit: 120)))),
        ]
        for row in rows {
            XCTAssertEqual(TaskDraftPolicy.validateTitle(row.raw), row.expected, row.name)
        }
    }

    func test_BT_AC23_titleLimit_isTheEntityConstant120() {
        // Given the entity constant; Then it is 120 (the policy and the counters read it).
        XCTAssertEqual(ToDoSprint.Task.maxTitleLength, 120)
    }

    // MARK: Whole draft (AC-6, AC-7, AC-9, AC-10, AC-11, AC-24, AC-49, AC-30 bucket rule)

    func test_BT_AC6_AC7_AC9_AC10_AC11_AC24_AC30_AC49_validate_table() {
        // Given each draft, today = Thu 3 Jan 2030 and the known buckets Inbox, Work, Home;
        // When validate runs; Then the validated fields or every issue found.
        let today = F.today
        let rows: [DraftRow] = [
            DraftRow(name: "AC-6 title only: effort 1, Someday",
                     draft: Self.draft(), today: today, known: known,
                     expected: .success(Self.fields())),
            DraftRow(name: "AC-49 title saved trimmed",
                     draft: Self.draft(title: "  Call bank \n"), today: today, known: known,
                     expected: .success(Self.fields(title: "Call bank"))),
            DraftRow(name: "AC-7 spaces-only title",
                     draft: Self.draft(title: "    "), today: today, known: known,
                     expected: .failure(Self.issues(.titleEmpty))),
            DraftRow(name: "AC-23 121-character title",
                     draft: Self.draft(title: F.title(length: 121)), today: today, known: known,
                     expected: .failure(Self.issues(.titleTooLong(limit: 120)))),
            DraftRow(name: "effort is kept (10)",
                     draft: Self.draft(effort: 10), today: today, known: known,
                     expected: .success(Self.fields(effort: 10))),
            DraftRow(name: "AC-9 Firm without a date",
                     draft: Self.draft(kind: .firm, day: nil), today: today, known: known,
                     expected: .failure(Self.issues(.deadlineDateRequired))),
            DraftRow(name: "AC-9 Soft without a date",
                     draft: Self.draft(kind: .soft, day: nil), today: today, known: known,
                     expected: .failure(Self.issues(.deadlineDateRequired))),
            DraftRow(name: "Firm with a later date",
                     draft: Self.draft(kind: .firm, day: F.thu10Jan), today: today, known: known,
                     expected: .success(Self.fields(deadline: .firm(F.thu10Jan)))),
            DraftRow(name: "Soft with a later date",
                     draft: Self.draft(kind: .soft, day: F.wed16Jan), today: today, known: known,
                     expected: .success(Self.fields(deadline: .soft(F.wed16Jan)))),
            DraftRow(name: "AC-24 Firm today accepted",
                     draft: Self.draft(kind: .firm, day: today), today: today, known: known,
                     expected: .success(Self.fields(deadline: .firm(today)))),
            DraftRow(name: "AC-24 Soft today accepted",
                     draft: Self.draft(kind: .soft, day: today), today: today, known: known,
                     expected: .success(Self.fields(deadline: .soft(today)))),
            DraftRow(name: "AC-24 Firm tomorrow accepted",
                     draft: Self.draft(kind: .firm, day: F.tomorrow), today: today, known: known,
                     expected: .success(Self.fields(deadline: .firm(F.tomorrow)))),
            DraftRow(name: "AC-24 Firm yesterday rejected",
                     draft: Self.draft(kind: .firm, day: F.yesterday), today: today, known: known,
                     expected: .failure(Self.issues(.deadlineDateInPast))),
            DraftRow(name: "AC-24 Soft yesterday rejected",
                     draft: Self.draft(kind: .soft, day: F.yesterday), today: today, known: known,
                     expected: .failure(Self.issues(.deadlineDateInPast))),
            DraftRow(name: "AC-24 across the year boundary: 31 Dec 2029 is before 1 Jan 2030",
                     draft: Self.draft(kind: .firm, day: Fixtures.day(2029, 12, 31)), today: Fixtures.day(2030, 1, 1),
                     known: known, expected: .failure(Self.issues(.deadlineDateInPast))),
            DraftRow(name: "AC-24 a year earlier on the same day is past",
                     draft: Self.draft(kind: .firm, day: Fixtures.day(2029, 1, 3)), today: today, known: known,
                     expected: .failure(Self.issues(.deadlineDateInPast))),
            DraftRow(name: "AC-10 Someday stores no date even when a day is given",
                     draft: Self.draft(kind: .someday, day: F.thu10Jan), today: today, known: known,
                     expected: .success(Self.fields(deadline: .someday))),
            DraftRow(name: "AC-10 Someday with a past day: no date and no past-date issue",
                     draft: Self.draft(kind: .someday, day: F.yesterday), today: today, known: known,
                     expected: .success(Self.fields(deadline: .someday))),
            DraftRow(name: "bucket required: nil",
                     draft: Self.draft(bucket: nil), today: today, known: known,
                     expected: .failure(Self.issues(.bucketRequired))),
            DraftRow(name: "bucket required: unknown (deleted) bucket",
                     draft: Self.draft(bucket: F.bucketID(99)), today: today, known: known,
                     expected: .failure(Self.issues(.bucketRequired))),
            DraftRow(name: "bucket required: no buckets exist",
                     draft: Self.draft(bucket: F.work.id), today: today, known: [],
                     expected: .failure(Self.issues(.bucketRequired))),
            DraftRow(name: "another known bucket is kept",
                     draft: Self.draft(bucket: F.home.id), today: today, known: known,
                     expected: .success(Self.fields(bucket: F.home.id))),
            DraftRow(name: "all issues collected: empty title, Firm without date, no bucket",
                     draft: Self.draft(title: " ", kind: .firm, day: nil, bucket: nil), today: today, known: known,
                     expected: .failure(Self.issues(.titleEmpty, .deadlineDateRequired, .bucketRequired))),
            DraftRow(name: "all issues collected: too long, past date, unknown bucket",
                     draft: Self.draft(title: F.title(length: 121), kind: .soft, day: F.yesterday, bucket: F.bucketID(99)),
                     today: today, known: known,
                     expected: .failure(Self.issues(.titleTooLong(limit: 120), .deadlineDateInPast, .bucketRequired))),
        ]
        for row in rows {
            XCTAssertEqual(TaskDraftPolicy.validate(draft: row.draft, today: row.today, knownBucketIDs: row.known),
                           row.expected, row.name)
        }
    }

    func test_BT_AC24_todayIsAParameter_sameDraftFlipsWithToday() {
        // Given a Firm draft due Thu 10 Jan;
        // When validated with today = Thu 10 Jan, then with today = Fri 11 Jan;
        // Then it is accepted on the day itself and rejected the day after (time is never read from a clock).
        let draft = Self.draft(kind: .firm, day: F.thu10Jan)
        XCTAssertEqual(TaskDraftPolicy.validate(draft: draft, today: F.thu10Jan, knownBucketIDs: known),
                       .success(Self.fields(deadline: .firm(F.thu10Jan))))
        XCTAssertEqual(TaskDraftPolicy.validate(draft: draft, today: Fixtures.day(2030, 1, 11), knownBucketIDs: known),
                       .failure(Self.issues(.deadlineDateInPast)))
    }
}
