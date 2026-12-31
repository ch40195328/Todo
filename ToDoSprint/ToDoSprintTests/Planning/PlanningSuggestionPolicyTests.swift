import Foundation
import XCTest
@testable import ToDoSprint

/// `PlanningSuggestionPolicy` (PL 3.2, 3.6; PL TSD 6.2), table-driven with explicit days.
/// Next-sprint window: sprint 2, Sun 13 Jan to Sat 26 Jan 2030. This-sprint window: sprint 2 from
/// today (day 1 or 2) to Sat 26 Jan.
final class PlanningSuggestionPolicyTests: XCTestCase {

    private typealias P = PlanningFixtures
    private typealias F = TasksFixtures

    private let bucketIDs: Set<BucketID> = Set(PlanningFixtures.allBuckets.map(\.id))

    private struct Row {
        let name: String
        let task: ToDoSprint.Task
        let suggested: Bool
    }

    private func assertRows(_ rows: [Row], window: PlanningWindow, file: StaticString = #filePath, line: UInt = #line) {
        for row in rows {
            XCTAssertEqual(PlanningSuggestionPolicy.isSuggested(row.task, window: window, bucketIDs: bucketIDs), row.suggested,
                           row.name, file: file, line: line)
        }
    }

    // MARK: isSuggested, next-sprint mode

    func test_PL_AC1_AC31_nextMode_firmAndSoftInsideTheNextSprint_includingFirstAndLastDay_suggested() {
        // Given open Firm and Soft tasks in no sprint, not expired, due on the first day, inside, and on the last day;
        // When checked against the next-sprint window;
        // Then each is suggested (the last day counts as inside, AC-31).
        assertRows([
            Row(name: "Firm on the first day, Sun 13 Jan", task: P.task(1, title: "a", deadline: .firm(P.s2Start)), suggested: true),
            Row(name: "Soft on the first day, Sun 13 Jan", task: P.task(2, title: "b", deadline: .soft(P.s2Start)), suggested: true),
            Row(name: "Firm inside, Wed 16 Jan", task: P.taxReturn, suggested: true),
            Row(name: "Soft inside, Wed 16 Jan", task: P.renewPassport, suggested: true),
            Row(name: "Firm on the last day, Sat 26 Jan", task: P.task(3, title: "c", deadline: .firm(P.s2Last)), suggested: true),
            Row(name: "Soft on the last day, Sat 26 Jan", task: P.task(4, title: "d", deadline: .soft(P.s2Last)), suggested: true),
        ], window: P.nextWindowSprint2)
    }

    func test_PL_AC2_AC34_nextMode_deadlineOutsideTheNextSprint_notSuggested() {
        // Given open tasks in no sprint due the day after the sprint, far after it, on the current sprint's
        // last day, and earlier in the current sprint;
        // When checked against the next-sprint window;
        // Then none is suggested (AC-2 day after; AC-34 inside the current sprint).
        assertRows([
            Row(name: "the day after the last day, Sun 27 Jan", task: P.orderGlasses, suggested: false),
            Row(name: "far future, Sat 9 Feb", task: P.task(1, title: "a", deadline: .firm(P.s3Last)), suggested: false),
            Row(name: "the day before the first day, Sat 12 Jan (current sprint)", task: P.returnParcel, suggested: false),
            Row(name: "inside the current sprint, Fri 11 Jan", task: P.task(2, title: "b", deadline: .firm(P.checkDay)), suggested: false),
        ], window: P.nextWindowSprint2)
    }

    func test_PL_AC3_someday_neverSuggested() {
        // Given an open Someday task in no sprint;
        // When checked against the next-sprint and this-sprint windows;
        // Then it is not suggested.
        XCTAssertFalse(PlanningSuggestionPolicy.isSuggested(P.cleanGarage, window: P.nextWindowSprint2, bucketIDs: bucketIDs))
        XCTAssertFalse(PlanningSuggestionPolicy.isSuggested(P.cleanGarage, window: P.thisWindowSprint2(today: P.s2Start), bucketIDs: bucketIDs))
    }

    func test_PL_AC4_doneTaskDueInside_notSuggested() {
        // Given a task due Wed 16 Jan (Firm) that is done and in no sprint, and one done in the current sprint;
        // When checked against the next-sprint window;
        // Then neither is suggested.
        assertRows([
            Row(name: "done, no sprint", task: P.task(1, title: "a", deadline: .firm(P.wed16Jan), status: .done(on: P.s1Day5)), suggested: false),
            Row(name: "done in sprint 1", task: P.task(2, title: "b", deadline: .soft(P.wed16Jan), status: .done(on: P.s1Day5),
                                                    membership: P.member(P.s1Start)), suggested: false),
        ], window: P.nextWindowSprint2)
    }

    func test_PL_AC26_expiredTask_notSuggested_evenWhenItsDateIsInsideAfterAClockChange() {
        // Given a task in Expired (expiredOn set): one due Thu 10 Jan, and one due Wed 16 Jan that expired before
        // the clock was set back (a clock change never returns a task from Expired);
        // When checked against the next-sprint window;
        // Then neither is suggested.
        assertRows([
            Row(name: "expired, due Thu 10 Jan", task: P.task(1, title: "a", deadline: .firm(P.day(2030, 1, 10)), expiredOn: P.day(2030, 1, 10)),
                suggested: false),
            Row(name: "expired, date inside after the clock was set back",
                task: P.task(2, title: "b", deadline: .soft(P.wed16Jan), expiredOn: P.wed16Jan), suggested: false),
        ], window: P.nextWindowSprint2)
    }

    func test_PL_AC10_taskInAnySprint_includingCarried_notSuggested() {
        // Given tasks due Wed 16 Jan in the current sprint, in the Next sprint section (accepted or added),
        // and carried into the next sprint (carried count 1);
        // When checked against the next-sprint window;
        // Then none is suggested.
        assertRows([
            Row(name: "in sprint 1", task: P.task(1, title: "a", deadline: .firm(P.wed16Jan), membership: P.member(P.s1Start)), suggested: false),
            Row(name: "in the next sprint", task: P.task(2, title: "b", deadline: .firm(P.wed16Jan), membership: P.member(P.s2Start)), suggested: false),
            Row(name: "accepted into the next sprint", task: P.task(3, title: "c", deadline: .soft(P.wed16Jan), membership: P.member(P.s2Start),
                                                                    memory: PlanningMemory(accepted: [P.s2Start])), suggested: false),
            Row(name: "carried, count 1", task: P.task(4, title: "d", deadline: .soft(P.wed16Jan), membership: P.member(P.s2Start, carried: 1)),
                suggested: false),
            Row(name: "draft report, unfinished in sprint 1", task: P.draftReport, suggested: false),
        ], window: P.nextWindowSprint2)
    }

    func test_PL_AC7_AC20_AC45_skippedForThePlannedSprint_notSuggested_skippedForAnotherSprint_suggested() {
        // Given Tax return skipped for sprint 2 (Sun 13 Jan), and a copy skipped only for sprint 3 (Sun 27 Jan);
        // When checked against the next-sprint window for sprint 2;
        // Then the first is not suggested and the second is.
        assertRows([
            Row(name: "skipped for sprint 2", task: P.with(P.taxReturn, skipped: [P.s2Start]), suggested: false),
            Row(name: "skipped for sprint 3 only", task: P.with(P.taxReturn, skipped: [P.s3Start]), suggested: true),
        ], window: P.nextWindowSprint2)
    }

    func test_PL_AC47_untouchedSuggestion_noMemory_staysSuggested() {
        // Given Tax return with no planning memory at all (left untouched when planning was closed);
        // When checked against the next-sprint window;
        // Then it is still suggested (closing is not a skip).
        XCTAssertTrue(PlanningSuggestionPolicy.isSuggested(P.taxReturn, window: P.nextWindowSprint2, bucketIDs: bucketIDs))
    }

    func test_PL_unknownBucket_notSuggested() {
        // Given a task due Wed 16 Jan whose bucket is not among the known buckets;
        // When checked against the next-sprint window;
        // Then it is not suggested (defensive, BT TSD 3).
        let orphan = P.task(1, title: "orphan", deadline: .firm(P.wed16Jan), bucket: Bucket(id: F.bucketID(99), name: "Gone", createdAt: P.now))
        XCTAssertFalse(PlanningSuggestionPolicy.isSuggested(orphan, window: P.nextWindowSprint2, bucketIDs: bucketIDs))
    }

    // MARK: isSuggested, this-sprint mode (AC-36)

    func test_PL_AC36_AC31_thisMode_fromTodayToTheLastDay_suggested_beforeTodayOrAfterTheLastDay_not() {
        // Given this-sprint planning on day 2 of sprint 2 (Mon 14 Jan), window Mon 14 Jan to Sat 26 Jan;
        // When open tasks in no sprint are checked;
        // Then due today, inside and on the last day are suggested; due yesterday (not yet evaluated) and
        // the day after the last day are not.
        assertRows([
            Row(name: "due today, Mon 14 Jan", task: P.task(1, title: "a", deadline: .soft(P.s2Day2)), suggested: true),
            Row(name: "due Wed 16 Jan", task: P.taxReturn, suggested: true),
            Row(name: "due on the last day, Sat 26 Jan", task: P.task(2, title: "b", deadline: .firm(P.s2Last)), suggested: true),
            Row(name: "due yesterday, Sun 13 Jan", task: P.task(3, title: "c", deadline: .firm(P.s2Start)), suggested: false),
            Row(name: "due the day after, Sun 27 Jan", task: P.orderGlasses, suggested: false),
            Row(name: "in the active sprint", task: P.task(4, title: "d", deadline: .firm(P.wed16Jan), membership: P.member(P.s2Start)),
                suggested: false),
        ], window: P.thisWindowSprint2(today: P.s2Day2))
    }

    func test_PL_AC7_thisMode_skipMadeInNextModeForTheSameSprint_stillApplies() {
        // Given Tax return skipped in next-sprint planning for sprint 2 (key Sun 13 Jan);
        // When this-sprint planning runs on day 1 of sprint 2;
        // Then it is not suggested (the skip belongs to the planned sprint, PL UX 4.4).
        XCTAssertFalse(PlanningSuggestionPolicy.isSuggested(P.with(P.taxReturn, skipped: [P.s2Start]),
                                                             window: P.thisWindowSprint2(today: P.s2Start), bucketIDs: bucketIDs))
    }

    // MARK: suggestions: content and order (AC-1, AC-5, AC-22, AC-36)

    func test_PL_AC1_AC5_suggestions_exampleSet_onlyEligible_placementNone_withBucketName() {
        // Given the UX example set on the check day of sprint 1;
        // When the next-sprint suggestions are built;
        // Then exactly Tax return (Work) and Renew passport (Home) are listed, in that order, placed `.none`.
        let suggestions = PlanningSuggestionPolicy.suggestions(tasks: P.exampleTasks, buckets: P.allBuckets, window: P.nextWindowSprint2)

        XCTAssertEqual(suggestions, [
            PlacedTask(task: P.taxReturn, placement: .none, bucketName: "Work"),
            PlacedTask(task: P.renewPassport, placement: .none, bucketName: "Home"),
        ])
    }

    func test_PL_AC22_order_byDate_thenFirmBeforeSoft_thenOldestCreated_thenID() {
        // Given suggestions: Soft Sun 20 Jan; Soft Wed 16 Jan created 09:00; Firm Wed 16 Jan created 11:00;
        // Firm Wed 16 Jan created 10:00; Soft Wed 16 Jan created 09:00 with a higher id; Firm Mon 14 Jan;
        // When ordered;
        // Then Mon 14 Firm; Wed 16 Firm 10:00, Firm 11:00; Wed 16 Soft 09:00 (lower id), Soft 09:00 (higher id); Sun 20 Soft.
        let firm14 = P.task(11, title: "firm 14", deadline: .firm(P.s2Day2), createdAt: Fixtures.utc(2030, 1, 2, 8))
        let firm16Late = P.task(12, title: "firm 16 late", deadline: .firm(P.wed16Jan), createdAt: Fixtures.utc(2030, 1, 1, 11))
        let firm16Early = P.task(13, title: "firm 16 early", deadline: .firm(P.wed16Jan), createdAt: Fixtures.utc(2030, 1, 1, 10))
        let soft16LowID = P.task(14, title: "soft 16 low id", deadline: .soft(P.wed16Jan), createdAt: Fixtures.utc(2030, 1, 1, 9))
        let soft16HighID = P.task(15, title: "soft 16 high id", deadline: .soft(P.wed16Jan), createdAt: Fixtures.utc(2030, 1, 1, 9))
        let soft20 = P.task(16, title: "soft 20", deadline: .soft(P.sun20Jan), createdAt: Fixtures.utc(2029, 12, 1, 9))
        let input = [soft20, soft16HighID, firm16Late, soft16LowID, firm16Early, firm14]

        let order = PlanningSuggestionPolicy.suggestions(tasks: input, buckets: P.allBuckets, window: P.nextWindowSprint2).map(\.task.id)

        XCTAssertEqual(order, [firm14.id, firm16Early.id, firm16Late.id, soft16LowID.id, soft16HighID.id, soft20.id])
    }

    func test_PL_AC36_thisMode_suggestions_dueTodayToLastDay_firmFirst() {
        // Given day 1 of sprint 2 and tasks in no sprint: Soft Sun 13 Jan (today), Firm Sun 13 Jan, Soft Sat 26 Jan,
        // Soft Sun 27 Jan, Firm Wed 16 Jan in the active sprint;
        // When the this-sprint suggestions are built;
        // Then Firm 13, Soft 13, Soft 26 are listed in that order.
        let soft13 = P.task(21, title: "soft 13", deadline: .soft(P.s2Start), createdAt: Fixtures.utc(2030, 1, 1, 8))
        let firm13 = P.task(22, title: "firm 13", deadline: .firm(P.s2Start), createdAt: Fixtures.utc(2030, 1, 1, 9))
        let soft26 = P.task(23, title: "soft 26", deadline: .soft(P.s2Last))
        let inSprint = P.task(24, title: "in sprint", deadline: .firm(P.wed16Jan), membership: P.member(P.s2Start))

        let order = PlanningSuggestionPolicy.suggestions(tasks: [soft26, P.orderGlasses, inSprint, soft13, firm13],
                                                         buckets: P.allBuckets, window: P.thisWindowSprint2(today: P.s2Start)).map(\.task.id)

        XCTAssertEqual(order, [firm13.id, soft13.id, soft26.id])
    }

    func test_PL_suggestions_noCountLimit() {
        // Given 40 Firm tasks due inside the next sprint;
        // When the suggestions are built;
        // Then all 40 are listed.
        let many = (0..<40).map { P.task(100 + $0, title: "t\($0)", deadline: .firm(P.s2Start.adding(days: $0 % 14))) }

        XCTAssertEqual(PlanningSuggestionPolicy.suggestions(tasks: many, buckets: P.allBuckets, window: P.nextWindowSprint2).count, 40)
    }

    func test_PL_AC14_suggestions_noTaskDueInside_empty() {
        // Given only tasks that are not due inside sprint 2 or are already in a sprint;
        // When the suggestions are built;
        // Then the list is empty.
        let tasks = [P.orderGlasses, P.returnParcel, P.draftReport, P.bookDentist, P.cleanGarage]

        XCTAssertEqual(PlanningSuggestionPolicy.suggestions(tasks: tasks, buckets: P.allBuckets, window: P.nextWindowSprint2), [])
    }

    // MARK: hasHandledSuggestions (AC-41; PL 3.6)

    func test_PL_AC41_hasHandled_skipOrAcceptForThePlannedSprint_true() {
        // Given one task skipped for sprint 2, or one accepted for sprint 2;
        // When checked against the window for sprint 2;
        // Then something was handled.
        XCTAssertTrue(PlanningSuggestionPolicy.hasHandledSuggestions(tasks: [P.with(P.taxReturn, skipped: [P.s2Start]), P.renewPassport],
                                                                      window: P.nextWindowSprint2))
        let accepted = P.with(P.with(P.taxReturn, accepted: [P.s2Start]), membership: P.member(P.s2Start))
        XCTAssertTrue(PlanningSuggestionPolicy.hasHandledSuggestions(tasks: [accepted], window: P.nextWindowSprint2))
    }

    func test_PL_AC41_hasHandled_noMemory_orOnlyOtherSprints_false() {
        // Given tasks with no memory, or with marks only for sprint 3;
        // When checked against the window for sprint 2;
        // Then nothing was handled (a picker Add sets no mark).
        XCTAssertFalse(PlanningSuggestionPolicy.hasHandledSuggestions(tasks: P.exampleTasks, window: P.nextWindowSprint2))
        XCTAssertFalse(PlanningSuggestionPolicy.hasHandledSuggestions(tasks: [P.with(P.taxReturn, skipped: [P.s3Start], accepted: [P.s3Start])],
                                                                       window: P.nextWindowSprint2))
        XCTAssertFalse(PlanningSuggestionPolicy.hasHandledSuggestions(tasks: [], window: P.nextWindowSprint2))
    }

    // MARK: hasAnyTask (PL 3.6)

    func test_PL_noTasksAtAll_hasAnyTask_false_onlyCompletedTasks_false() {
        // Given no placed task, or only tasks completed outside a sprint;
        // When checked;
        // Then there is no task ("No tasks yet").
        XCTAssertFalse(PlanningSuggestionPolicy.hasAnyTask(placed: []))
        let completed = P.placed(P.task(1, title: "a", status: .done(on: P.s1Day5)), .completed)
        XCTAssertFalse(PlanningSuggestionPolicy.hasAnyTask(placed: [completed]))
    }

    func test_PL_hasAnyTask_trueForOpenInSprintDoneSectionOrExpired() {
        // Given a single task placed none (including an expired one), this sprint, next sprint, or done in this sprint;
        // When checked;
        // Then there is a task.
        let rows: [PlacedTask] = [
            P.placed(P.cleanGarage, .none),
            P.placed(P.task(1, title: "expired", deadline: .firm(P.s1Day5), expiredOn: P.s1Day5), .none),
            P.placed(P.draftReport, .thisSprint),
            P.placed(P.bookDentist, .nextSprint),
            P.placed(P.task(2, title: "done", status: .done(on: P.s1Day5), membership: P.member(P.s1Start)), .doneInThisSprint),
        ]
        for row in rows {
            XCTAssertTrue(PlanningSuggestionPolicy.hasAnyTask(placed: [row]), row.task.title)
        }
    }
}
