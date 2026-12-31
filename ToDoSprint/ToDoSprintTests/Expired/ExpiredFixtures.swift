import Foundation
import XCTest
@testable import ToDoSprint

/// Track B (Expired bucket) test data. The APP-FLOW example calendar in 2029/2030 so the weekdays are
/// real: sprint 1 runs Sun 30 Dec 2029 to Sat 12 Jan 2030; today is Wed 9 Jan 2030 (EX AC-37).
/// Buckets are `TasksFixtures`' Inbox, Work and Home. Every value is written out by hand; nothing reads
/// the real clock.
enum ExpiredFixtures {
    typealias F = TasksFixtures

    static func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay { Fixtures.day(year, month, day) }

    /// Wed 9 Jan 2030.
    static let today = day(2030, 1, 9)
    /// Tue 8 Jan 2030.
    static let yesterday = day(2030, 1, 8)
    /// Thu 10 Jan 2030 (today + 1).
    static let tomorrow = day(2030, 1, 10)
    /// Mon 7 Jan 2030.
    static let mon7Jan = day(2030, 1, 7)
    /// Fri 4 Jan 2030.
    static let fri4Jan = day(2030, 1, 4)
    /// Wed 16 Jan 2030 (today + 7).
    static let wed16Jan = day(2030, 1, 16)
    /// Fri 18 Jan 2030.
    static let fri18Jan = day(2030, 1, 18)
    /// Sat 12 Jan 2030, last day of sprint 1.
    static let sprintLastDay = Fixtures.sprintOneLastDay
    /// The instant `now()` returns: Wed 9 Jan 2030, 09:30 UTC.
    static let now = Fixtures.utc(2030, 1, 9, 9, 30)

    /// Sprint 1, evaluated through today, so `ensureDayEvaluated()` has nothing to do.
    static var schedule: SprintSchedule { Fixtures.scheduleSprintOne(evaluatedThrough: today) }

    /// An open task in Expired: `expiredOn` is its deadline day (EX TSD 2).
    static func expired(
        _ number: Int,
        title: String,
        effort: Int = 1,
        deadline: Deadline,
        bucket: Bucket = TasksFixtures.work,
        createdAt: Date = Fixtures.utc(2030, 1, 1, 12),
        ignoredSprintOfferDays: Set<CalendarDay> = []
    ) -> ToDoSprint.Task {
        ToDoSprint.Task(
            id: F.taskID(number),
            title: title,
            effort: F.effort(effort),
            deadline: deadline,
            bucketID: bucket.id,
            expiredOn: deadline.day,
            ignoredSprintOfferDays: ignoredSprintOfferDays,
            createdAt: createdAt
        )
    }

    /// An open task that is not in Expired.
    static func open(
        _ number: Int,
        title: String,
        effort: Int = 1,
        deadline: Deadline = .someday,
        bucket: Bucket = TasksFixtures.work,
        membership: SprintMembership? = nil,
        createdAt: Date = Fixtures.utc(2030, 1, 1, 12)
    ) -> ToDoSprint.Task {
        ToDoSprint.Task(
            id: F.taskID(number),
            title: title,
            effort: F.effort(effort),
            deadline: deadline,
            bucketID: bucket.id,
            sprintMembership: membership,
            createdAt: createdAt
        )
    }

    /// "Submit expenses", 2h, Firm, due Mon 7 Jan, Work: 2 days overdue.
    static let submitExpenses = expired(1, title: "Submit expenses", effort: 2, deadline: .firm(mon7Jan),
                                        bucket: F.work, createdAt: Fixtures.utc(2030, 1, 2, 10))
    /// "Pay invoice", 3h, Soft, due Mon 7 Jan, Home, created before Submit expenses: 2 days overdue.
    static let payInvoice = expired(2, title: "Pay invoice", effort: 3, deadline: .soft(mon7Jan),
                                    bucket: F.home, createdAt: Fixtures.utc(2030, 1, 1, 9))
    /// "Renew insurance", 1h, Soft, due Fri 4 Jan, Work: 5 days overdue (the most overdue).
    static let renewInsurance = expired(3, title: "Renew insurance", effort: 1, deadline: .soft(fri4Jan),
                                        bucket: F.work, createdAt: Fixtures.utc(2030, 1, 3, 8))
    /// "Call dentist", Firm, due Thu 10 Jan, Work: open, not expired.
    static let callDentist = open(4, title: "Call dentist", deadline: .firm(tomorrow), bucket: F.work)
    /// "Water plants", Soft, due today, Home: open, not expired (AC-36).
    static let waterPlants = open(5, title: "Water plants", deadline: .soft(today), bucket: F.home)
    /// "Read book", Someday, Home.
    static let readBook = open(6, title: "Read book", deadline: .someday, bucket: F.home)

    static var allBuckets: [Bucket] { F.allBuckets }

    /// Builds the graph every Track B CoreInteractor test uses.
    @MainActor
    static func makeGraph(
        tasks: [ToDoSprint.Task],
        buckets: [Bucket] = allBuckets,
        schedule: SprintSchedule? = ExpiredFixtures.schedule,
        today: CalendarDay = ExpiredFixtures.today,
        assistiveTechnologyRunning: Bool = false
    ) -> ExpiredGraph {
        let taskManager = FakeTaskManagerForExpired(tasks: tasks)
        let bucketManager = StubBucketManagerForTasks(buckets: buckets)
        let sprintManager = FakeSprintManagerForExpired(schedule: schedule)
        let dayManager = FakeDayManagerForExpired(today: today, now: now)
        let bars = FakeTransientBarManagerForExpired(assistiveTechnologyRunning: assistiveTechnologyRunning)
        let interactor = CoreInteractor(
            sprintManager: sprintManager,
            bucketManager: bucketManager,
            taskManager: taskManager,
            transientBarManager: bars,
            dayManager: dayManager
        )
        return ExpiredGraph(interactor: interactor, tasks: taskManager, buckets: bucketManager,
                            sprints: sprintManager, days: dayManager, bars: bars)
    }
}

@MainActor
struct ExpiredGraph {
    let interactor: CoreInteractor
    let tasks: FakeTaskManagerForExpired
    let buckets: StubBucketManagerForTasks
    let sprints: FakeSprintManagerForExpired
    let days: FakeDayManagerForExpired
    let bars: FakeTransientBarManagerForExpired
}

/// Runs `body` and checks it throws exactly `expected`.
@MainActor
func assertThrowsForExpired<E: Error & Equatable>(
    _ expected: E,
    file: StaticString = #filePath,
    line: UInt = #line,
    _ body: () async throws -> Void
) async {
    do {
        try await body()
        XCTFail("expected \(expected) to be thrown", file: file, line: line)
    } catch let error as E {
        if error != expected {
            XCTFail("expected \(expected), got \(error)", file: file, line: line)
        }
    } catch {
        XCTFail("expected \(expected), got \(error)", file: file, line: line)
    }
}

extension ExpiredGraph {
    /// A day change inside sprint 1 (up to Sat 12 Jan) after the day evaluation has run for it: the
    /// schedule is evaluated through `day` first (the evaluation writes the schedule before tasks,
    /// SP TSD 5.4), then today becomes `day`.
    func passMidnight(to day: CalendarDay) {
        sprints.setSchedule(Fixtures.scheduleSprintOne(evaluatedThrough: day))
        days.setToday(day)
    }
}
