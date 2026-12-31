import Foundation
import XCTest
@testable import ToDoSprint

/// ExpiryPolicy (EX TSD 6.1 to 6.3; EX 3.2 to 3.6). Pure, table-driven, every day passed explicitly.
/// The calendar is 2029/2030 (weekdays real): sprint 1 is Sun 30 Dec 2029 to Sat 12 Jan 2030.
final class ExpiryPolicyTests: XCTestCase {

    private typealias X = ExpiredFixtures
    private typealias F = TasksFixtures

    private func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay { Fixtures.day(year, month, day) }

    private func task(
        deadline: Deadline,
        status: TaskStatus = .open,
        membership: SprintMembership? = nil,
        expiredOn: CalendarDay? = nil,
        ignoredDays: Set<CalendarDay> = []
    ) -> ToDoSprint.Task {
        ToDoSprint.Task(
            id: F.taskID(1),
            title: "Submit expenses",
            effort: F.effort(2),
            deadline: deadline,
            bucketID: F.work.id,
            status: status,
            sprintMembership: membership,
            expiredOn: expiredOn,
            ignoredSprintOfferDays: ignoredDays,
            createdAt: Fixtures.utc(2030, 1, 2, 10)
        )
    }

    private var thisSprint: SprintMembership { SprintMembership(sprintStart: Fixtures.sprintOneStart, carriedCount: 0) }
    private var nextSprint: SprintMembership { SprintMembership(sprintStart: Fixtures.sprintTwoStart, carriedCount: 0) }

    // MARK: expire: when a task moves in (AC-1, AC-36, AC-45)

    func test_EX_AC1_AC36_expire_firmAndSoftOpen_deadlineBeforeToday_setsExpiredOnToTheDeadlineDay() {
        // Given open Firm and Soft tasks whose deadline day is before today (1 day, 2 days, across a
        // year end, and 400 days ago, so any number of passed midnights is handled in one run, AC-45);
        // When expire runs with that today;
        // Then expiredOn is the deadline day (not today), and the status stays open.
        let rows: [(deadline: Deadline, today: CalendarDay, line: UInt)] = [
            (.firm(day(2030, 1, 8)), day(2030, 1, 9), #line),
            (.soft(day(2030, 1, 8)), day(2030, 1, 9), #line),
            (.firm(day(2030, 1, 7)), day(2030, 1, 9), #line),
            (.soft(day(2030, 1, 7)), day(2030, 1, 9), #line),
            (.firm(day(2029, 12, 31)), day(2030, 1, 1), #line),
            (.soft(day(2029, 2, 28)), day(2029, 3, 1), #line),
            (.firm(day(2028, 12, 5)), day(2030, 1, 9), #line),
            (.soft(day(2028, 12, 5)), day(2030, 1, 9), #line),
        ]
        for row in rows {
            let result = ExpiryPolicy.expire(task(deadline: row.deadline), today: row.today)
            XCTAssertEqual(result.expiredOn, row.deadline.day, "expiredOn", line: row.line)
            XCTAssertEqual(result.status, .open, "status", line: row.line)
            XCTAssertTrue(ExpiryPolicy.isInExpired(result), "in Expired", line: row.line)
        }
    }

    func test_EX_AC4_AC36_expire_deadlineTodayOrLater_notExpired() {
        // Given open Firm and Soft tasks due today, tomorrow, or a year later;
        // When expire runs; Then each comes back unchanged (a task due today is not expired today).
        let today = X.today
        let deadlines: [Deadline] = [
            .firm(today), .soft(today),
            .firm(today.adding(days: 1)), .soft(today.adding(days: 1)),
            .firm(day(2031, 1, 9)), .soft(day(2031, 1, 9)),
        ]
        for deadline in deadlines {
            let original = task(deadline: deadline)
            let result = ExpiryPolicy.expire(original, today: today)
            XCTAssertEqual(result, original, "\(deadline)")
            XCTAssertFalse(ExpiryPolicy.isInExpired(result), "\(deadline)")
        }
    }

    func test_EX_AC36_dueToday_notExpiredToday_expiredTheNextDay_dueOneDayAgo() {
        // Given a Firm task due Wed 9 Jan;
        // When expire runs on Wed 9 Jan, then on Thu 10 Jan;
        // Then it is not expired on the 9th; on the 10th it is, with expiredOn 9 Jan and an overdue age of 1 day.
        let dueToday = task(deadline: .firm(X.today))

        let sameDay = ExpiryPolicy.expire(dueToday, today: X.today)
        let nextDay = ExpiryPolicy.expire(dueToday, today: X.tomorrow)

        XCTAssertNil(sameDay.expiredOn)
        XCTAssertEqual(nextDay.expiredOn, X.today)
        XCTAssertEqual(ExpiryPolicy.overdueAge(nextDay, today: X.tomorrow), .days(1))
    }

    func test_EX_AC2_someday_neverExpires() {
        // Given an open Someday task (in no sprint, this sprint or next sprint);
        // When expire runs today and 10 years later; Then it is returned unchanged.
        for membership in [nil, thisSprint, nextSprint] {
            let someday = task(deadline: .someday, membership: membership)
            XCTAssertEqual(ExpiryPolicy.expire(someday, today: X.today), someday)
            XCTAssertEqual(ExpiryPolicy.expire(someday, today: day(2040, 1, 9)), someday)
        }
    }

    func test_EX_AC3_done_neverExpires() {
        // Given Firm and Soft tasks done on Mon 7 Jan with deadlines yesterday and 400 days ago,
        // in no sprint or in this sprint's Done section;
        // When expire runs; Then each is returned unchanged (no expiredOn, membership kept, still done).
        let deadlines: [Deadline] = [.firm(X.yesterday), .soft(X.yesterday), .firm(day(2028, 12, 5)), .soft(day(2028, 12, 5))]
        for deadline in deadlines {
            for membership in [nil, thisSprint] {
                let done = task(deadline: deadline, status: .done(on: X.mon7Jan), membership: membership)
                XCTAssertEqual(ExpiryPolicy.expire(done, today: X.today), done, "\(deadline) \(String(describing: membership))")
            }
        }
    }

    // MARK: expire: what changes and what does not (AC-6, AC-23, SP AC-36)

    func test_EX_AC23_SP_AC36_expire_inThisOrNextSprint_clearsMembershipAndCarriedCount_staysOpen() {
        // Given open Firm and Soft tasks due yesterday, in this sprint (carried twice) or in the Next sprint section (carried once);
        // When expire runs; Then the membership is nil (so the carried count is gone), the status stays open
        // (never marked done), and expiredOn is the deadline day.
        let memberships = [
            SprintMembership(sprintStart: Fixtures.sprintOneStart, carriedCount: 2),
            SprintMembership(sprintStart: Fixtures.sprintTwoStart, carriedCount: 1),
        ]
        for membership in memberships {
            for deadline in [Deadline.firm(X.yesterday), .soft(X.yesterday)] {
                let result = ExpiryPolicy.expire(task(deadline: deadline, membership: membership), today: X.today)
                XCTAssertNil(result.sprintMembership, "\(membership) \(deadline)")
                XCTAssertEqual(result.status, .open, "\(membership) \(deadline)")
                XCTAssertEqual(result.expiredOn, X.yesterday, "\(membership) \(deadline)")
            }
        }
    }

    func test_EX_AC6_expire_keepsTitleEffortDeadlineBucketCreatedAtAndOfferMemory() {
        // Given an open Firm task due Mon 7 Jan in this sprint with an ignored offer day;
        // When expire runs on Wed 9 Jan;
        // Then only expiredOn and the membership change: title, effort, deadline type and date, bucket,
        // id, createdAt and the offer memory are the same.
        let original = task(deadline: .firm(X.mon7Jan), membership: thisSprint, ignoredDays: [X.mon7Jan])

        let result = ExpiryPolicy.expire(original, today: X.today)

        var expected = original
        expected.expiredOn = X.mon7Jan
        expected.sprintMembership = nil
        XCTAssertEqual(result, expected)
    }

    func test_EX_AC13_expire_isIdempotent_andExpiredOnStaysTheDeadlineDayOnLaterDays() {
        // Given a Soft task due Mon 7 Jan expired on Wed 9 Jan;
        // When expire runs again on Wed 9 Jan and on Fri 18 Jan;
        // Then nothing changes: expiredOn stays Mon 7 Jan (the deadline day, not the day the evaluation ran).
        let once = ExpiryPolicy.expire(task(deadline: .soft(X.mon7Jan)), today: X.today)

        XCTAssertEqual(ExpiryPolicy.expire(once, today: X.today), once)
        XCTAssertEqual(ExpiryPolicy.expire(once, today: X.fri18Jan), once)
        XCTAssertEqual(once.expiredOn, X.mon7Jan)
    }

    func test_EX_AC33_clockSetBack_expiredTaskStaysInExpired() {
        // Given a Firm task due Mon 7 Jan already in Expired;
        // When expire runs with a today before the deadline (clock or time zone set back to Sat 5 Jan, or to Mon 7 Jan);
        // Then it is returned unchanged: expire never clears expiredOn, so nothing returns from Expired.
        let inExpired = task(deadline: .firm(X.mon7Jan), expiredOn: X.mon7Jan)

        for setBack in [day(2030, 1, 5), X.mon7Jan, day(2029, 6, 1)] {
            let result = ExpiryPolicy.expire(inExpired, today: setBack)
            XCTAssertEqual(result, inExpired, "\(setBack)")
            XCTAssertTrue(ExpiryPolicy.isInExpired(result), "\(setBack)")
        }
    }

    // MARK: isInExpired (EX TSD 6.3)

    func test_EX_isInExpired_onlyOpenWithExpiredOn() {
        // Then: open + expiredOn -> true; open without -> false; done with expiredOn (marked done from Expired) -> false.
        XCTAssertTrue(ExpiryPolicy.isInExpired(task(deadline: .firm(X.mon7Jan), expiredOn: X.mon7Jan)))
        XCTAssertFalse(ExpiryPolicy.isInExpired(task(deadline: .firm(X.mon7Jan))))
        XCTAssertFalse(ExpiryPolicy.isInExpired(task(deadline: .firm(X.mon7Jan), status: .done(on: X.today), expiredOn: X.mon7Jan)))
        XCTAssertFalse(ExpiryPolicy.isInExpired(task(deadline: .someday)))
    }

    // MARK: extend (AC-9, AC-10, AC-15, AC-25 to AC-27, AC-37)

    func test_EX_AC37_extend_plusOneDayAndPlusOneWeek_countFromToday_notFromTheOldDeadline() {
        // Given today is Wed 9 Jan and an expired Firm task was due Mon 7 Jan;
        // When extended "+1 day" and "+1 week" keeping Firm;
        // Then the new deadlines are Thu 10 Jan and Wed 16 Jan.
        let inExpired = task(deadline: .firm(X.mon7Jan), expiredOn: X.mon7Jan)

        let oneDay = ExpiryPolicy.extend(inExpired, request: .dated(.firm, .plusOneDay), today: X.today)
        let oneWeek = ExpiryPolicy.extend(inExpired, request: .dated(.firm, .plusOneWeek), today: X.today)

        XCTAssertEqual(try oneDay.get().deadline, .firm(day(2030, 1, 10)))
        XCTAssertEqual(try oneWeek.get().deadline, .firm(day(2030, 1, 16)))
    }

    func test_EX_AC37_extend_quickOptions_acrossMonthAndYearEnds() {
        // Given an expired Soft task; When extended with quick options on days at month and year ends;
        // Then +1 day and +1 week are civil-day arithmetic from that today.
        let rows: [(today: CalendarDay, oneDay: CalendarDay, oneWeek: CalendarDay, line: UInt)] = [
            (day(2030, 1, 31), day(2030, 2, 1), day(2030, 2, 7), #line),
            (day(2029, 12, 31), day(2030, 1, 1), day(2030, 1, 7), #line),
            (day(2028, 2, 28), day(2028, 2, 29), day(2028, 3, 6), #line),
            (day(2030, 2, 28), day(2030, 3, 1), day(2030, 3, 7), #line),
        ]
        for row in rows {
            let old = row.today.adding(days: -3)
            let inExpired = task(deadline: .soft(old), expiredOn: old)
            XCTAssertEqual(try ExpiryPolicy.extend(inExpired, request: .dated(.soft, .plusOneDay), today: row.today).get().deadline,
                           .soft(row.oneDay), line: row.line)
            XCTAssertEqual(try ExpiryPolicy.extend(inExpired, request: .dated(.soft, .plusOneWeek), today: row.today).get().deadline,
                           .soft(row.oneWeek), line: row.line)
        }
    }

    func test_EX_AC9_extend_clearsExpiredOn_keepsTitleEffortBucketStatusAndOfferMemory_notInASprint() {
        // Given an expired Firm task (title, 2h, Work, an ignored offer day);
        // When extended to a chosen Fri 18 Jan;
        // Then it is a normal open task again: expiredOn nil, no sprint membership, deadline Firm Fri 18 Jan,
        // and title, effort, bucket, status, id, createdAt and offer memory are unchanged.
        let inExpired = task(deadline: .firm(X.mon7Jan), expiredOn: X.mon7Jan, ignoredDays: [X.tomorrow])

        let result = try? ExpiryPolicy.extend(inExpired, request: .dated(.firm, .chosen(X.fri18Jan)), today: X.today).get()

        var expected = inExpired
        expected.deadline = .firm(X.fri18Jan)
        expected.expiredOn = nil
        XCTAssertEqual(result, expected)
        XCTAssertNil(result?.sprintMembership)
        XCTAssertFalse(result.map(ExpiryPolicy.isInExpired) ?? true)
    }

    func test_EX_AC10_extend_chosenYesterday_dateInPast() {
        // Given an expired task and today Wed 9 Jan;
        // When the chosen day is Tue 8 Jan (or a year earlier);
        // Then the result is .dateInPast.
        let inExpired = task(deadline: .firm(X.mon7Jan), expiredOn: X.mon7Jan)
        for past in [X.yesterday, X.mon7Jan, day(2029, 1, 9)] {
            for kind in [DatedDeadlineKind.firm, .soft] {
                let result = ExpiryPolicy.extend(inExpired, request: .dated(kind, .chosen(past)), today: X.today)
                XCTAssertEqual(result, .failure(.dateInPast), "\(past) \(kind)")
            }
        }
    }

    func test_EX_AC9_AC10_extend_chosenToday_accepted_andNoMaximum() {
        // Given an expired task and today Wed 9 Jan;
        // When the chosen day is today, and when it is ten years later;
        // Then both are accepted with that date.
        let inExpired = task(deadline: .soft(X.mon7Jan), expiredOn: X.mon7Jan)

        let todayResult = ExpiryPolicy.extend(inExpired, request: .dated(.soft, .chosen(X.today)), today: X.today)
        let farResult = ExpiryPolicy.extend(inExpired, request: .dated(.soft, .chosen(day(2040, 1, 9))), today: X.today)

        XCTAssertEqual(try todayResult.get().deadline, .soft(X.today))
        XCTAssertEqual(try farResult.get().deadline, .soft(day(2040, 1, 9)))
    }

    func test_EX_AC26_extend_someday_dropsTheDate_leavesExpired_keepsBucket() {
        // Given an expired Firm task in Work;
        // When extended "Save as Someday";
        // Then the deadline is Someday (no date), expiredOn is nil, the bucket is still Work, no membership.
        let inExpired = task(deadline: .firm(X.mon7Jan), expiredOn: X.mon7Jan)

        let result = try? ExpiryPolicy.extend(inExpired, request: .someday, today: X.today).get()

        XCTAssertEqual(result?.deadline, .someday)
        XCTAssertNil(result?.deadline.day)
        XCTAssertNil(result?.expiredOn)
        XCTAssertEqual(result?.bucketID, F.work.id)
        XCTAssertNil(result?.sprintMembership)
    }

    func test_EX_AC27_extend_changesTypeBetweenFirmAndSoft_withTheNewDate() {
        // Given expired Firm and Soft tasks;
        // When extended "+1 week" with the other type;
        // Then the new type is saved with the new date.
        let firm = task(deadline: .firm(X.mon7Jan), expiredOn: X.mon7Jan)
        let soft = task(deadline: .soft(X.mon7Jan), expiredOn: X.mon7Jan)

        XCTAssertEqual(try ExpiryPolicy.extend(firm, request: .dated(.soft, .plusOneWeek), today: X.today).get().deadline,
                       .soft(X.wed16Jan))
        XCTAssertEqual(try ExpiryPolicy.extend(soft, request: .dated(.firm, .plusOneDay), today: X.today).get().deadline,
                       .firm(X.tomorrow))
        XCTAssertEqual(try ExpiryPolicy.extend(firm, request: .dated(.firm, .chosen(X.fri18Jan)), today: X.today).get().deadline,
                       .firm(X.fri18Jan))
    }

    func test_EX_extend_taskNotInExpired_rejectedAsNotExpired() {
        // Given tasks that are not in Expired: open and not expired, Someday, done after being expired;
        // When any extend request is applied; Then the result is .notExpired.
        let notExpired: [ToDoSprint.Task] = [
            task(deadline: .firm(X.tomorrow)),
            task(deadline: .someday),
            task(deadline: .firm(X.mon7Jan), status: .done(on: X.today), expiredOn: X.mon7Jan),
        ]
        let requests: [ExtendRequest] = [.dated(.firm, .plusOneDay), .dated(.soft, .plusOneWeek),
                                         .dated(.firm, .chosen(X.fri18Jan)), .someday]
        for candidate in notExpired {
            for request in requests {
                XCTAssertEqual(ExpiryPolicy.extend(candidate, request: request, today: X.today), .failure(.notExpired),
                               "\(candidate.deadline) \(candidate.status) \(request)")
            }
        }
    }

    func test_EX_AC15_extendedTask_whoseNewDeadlinePasses_expiresAgain() {
        // Given an expired task extended "+1 day" on Wed 9 Jan (new deadline Thu 10 Jan);
        // When expire runs on Thu 10 Jan, then on Fri 11 Jan;
        // Then it is not expired on the 10th, and is expired again on the 11th with expiredOn Thu 10 Jan.
        let inExpired = task(deadline: .firm(X.mon7Jan), expiredOn: X.mon7Jan)
        guard let extended = try? ExpiryPolicy.extend(inExpired, request: .dated(.firm, .plusOneDay), today: X.today).get() else {
            return XCTFail("extend failed")
        }

        XCTAssertNil(ExpiryPolicy.expire(extended, today: X.tomorrow).expiredOn)
        let again = ExpiryPolicy.expire(extended, today: day(2030, 1, 11))
        XCTAssertEqual(again.expiredOn, X.tomorrow)
        XCTAssertTrue(ExpiryPolicy.isInExpired(again))
    }

    // MARK: overdueAge (AC-5, AC-36, AC-51)

    func test_EX_AC5_AC51_overdueAge_wholeDays_andNotCountedAfterAClockSetBack() {
        // Given a task in Expired with deadline Mon 7 Jan;
        // When today is 8 Jan, 9 Jan, 21 Feb, 7 Jan (clock set back to the deadline day) or 4 Jan (3 days before);
        // Then the overdue age is 1, 2, 45 days, then .notCounted twice (never zero or negative).
        let inExpired = task(deadline: .firm(X.mon7Jan), expiredOn: X.mon7Jan)
        let rows: [(today: CalendarDay, expected: OverdueAge, line: UInt)] = [
            (day(2030, 1, 8), .days(1), #line),
            (day(2030, 1, 9), .days(2), #line),
            (day(2030, 2, 21), .days(45), #line),
            (day(2030, 1, 7), .notCounted, #line),
            (day(2030, 1, 4), .notCounted, #line),
        ]
        for row in rows {
            XCTAssertEqual(ExpiryPolicy.overdueAge(inExpired, today: row.today), row.expected, line: row.line)
        }
    }

    func test_EX_overdueAge_nilWhenNotInExpired() {
        // Given tasks not in Expired (open with a passed date but not yet evaluated, Someday, done);
        // Then overdueAge is nil.
        XCTAssertNil(ExpiryPolicy.overdueAge(task(deadline: .firm(X.tomorrow)), today: X.today))
        XCTAssertNil(ExpiryPolicy.overdueAge(task(deadline: .someday), today: X.today))
        XCTAssertNil(ExpiryPolicy.overdueAge(task(deadline: .firm(X.mon7Jan), status: .done(on: X.today), expiredOn: X.mon7Jan),
                                             today: X.today))
    }

    // MARK: quickDays (AC-37)

    func test_EX_AC37_quickDays_todayPlusOneAndPlusSeven() {
        // Given these todays; Then plusOneDay is today + 1 and plusOneWeek today + 7, across month,
        // year and leap-day boundaries.
        let rows: [(today: CalendarDay, oneDay: CalendarDay, oneWeek: CalendarDay, line: UInt)] = [
            (day(2030, 1, 9), day(2030, 1, 10), day(2030, 1, 16), #line),
            (day(2030, 1, 31), day(2030, 2, 1), day(2030, 2, 7), #line),
            (day(2029, 12, 31), day(2030, 1, 1), day(2030, 1, 7), #line),
            (day(2028, 2, 28), day(2028, 2, 29), day(2028, 3, 6), #line),
            (day(2028, 2, 29), day(2028, 3, 1), day(2028, 3, 7), #line),
            (day(2030, 2, 28), day(2030, 3, 1), day(2030, 3, 7), #line),
        ]
        for row in rows {
            XCTAssertEqual(ExpiryPolicy.quickDays(today: row.today),
                           ExtendQuickDays(plusOneDay: row.oneDay, plusOneWeek: row.oneWeek), line: row.line)
        }
    }
}
