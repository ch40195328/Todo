import Foundation
@testable import ToDoSprint

/// Iteration 4 Track B (planning) test data. The PL UX example calendar placed in 2029/2030 so the
/// weekdays are real. Every Sprint and window is written out by hand, never built through the code under
/// test. Nothing reads the real clock.
///
/// 2-week sprints from Sun 30 Dec 2029:
/// - sprint 1: Sun 30 Dec 2029 to Sat 12 Jan 2030 (check day 13 = Fri 11 Jan)
/// - sprint 2: Sun 13 Jan to Sat 26 Jan (day 1 Sun 13, day 2 Mon 14, day 3 Tue 15)
/// - sprint 3: Sun 27 Jan to Sat 9 Feb
enum PlanningFixtures {
    typealias F = TasksFixtures

    static func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay { Fixtures.day(year, month, day) }

    static let oneWeek = Fixtures.weeks(1)
    static let twoWeeks = Fixtures.weeks(2)
    static let threeWeeks = Fixtures.weeks(3)
    static let fourWeeks = Fixtures.weeks(4)

    // MARK: Days

    /// Sun 30 Dec 2029, sprint 1 day 1.
    static let s1Start = day(2029, 12, 30)
    /// Thu 3 Jan 2030, sprint 1 day 5 (before the check day).
    static let s1Day5 = day(2030, 1, 3)
    /// Fri 11 Jan 2030, sprint 1 day 13: the check day.
    static let checkDay = day(2030, 1, 11)
    /// Sat 12 Jan 2030, last day of sprint 1.
    static let s1Last = day(2030, 1, 12)
    /// Sun 13 Jan 2030, sprint 2 day 1.
    static let s2Start = day(2030, 1, 13)
    /// Mon 14 Jan 2030, sprint 2 day 2.
    static let s2Day2 = day(2030, 1, 14)
    /// Tue 15 Jan 2030, sprint 2 day 3.
    static let s2Day3 = day(2030, 1, 15)
    /// Wed 16 Jan 2030.
    static let wed16Jan = day(2030, 1, 16)
    /// Sun 20 Jan 2030.
    static let sun20Jan = day(2030, 1, 20)
    /// Sat 26 Jan 2030, last day of sprint 2.
    static let s2Last = day(2030, 1, 26)
    /// Sun 27 Jan 2030, sprint 3 day 1 (the day after sprint 2).
    static let s3Start = day(2030, 1, 27)
    /// Sat 9 Feb 2030, last day of sprint 3.
    static let s3Last = day(2030, 2, 9)
    /// Sun 10 Feb 2030.
    static let s4Start = day(2030, 2, 10)

    /// The instant `now()` returns (never used for a date decision).
    static let now = Fixtures.utc(2030, 1, 11, 9, 30)

    // MARK: Sprints and schedules

    static let sprint1 = Sprint(start: s1Start, length: twoWeeks, lastDay: s1Last, nextSprintStart: s2Start)
    static let sprint2 = Sprint(start: s2Start, length: twoWeeks, lastDay: s2Last, nextSprintStart: s3Start)
    static let sprint3 = Sprint(start: s3Start, length: twoWeeks, lastDay: s3Last, nextSprintStart: s4Start)

    /// Sprint 1 (the first sprint of the app), evaluated through `day`.
    static func inSprint1(evaluatedThrough day: CalendarDay, nextLength: SprintLength? = nil) -> SprintSchedule {
        SprintSchedule(firstSprintStart: s1Start, currentSprint: sprint1, nextLength: nextLength ?? twoWeeks,
                       previousSprintStart: nil, evaluatedThrough: day)
    }

    /// Sprint 2 after the rollover from sprint 1, evaluated through `day`.
    static func inSprint2(evaluatedThrough day: CalendarDay) -> SprintSchedule {
        SprintSchedule(firstSprintStart: s1Start, currentSprint: sprint2, nextLength: twoWeeks,
                       previousSprintStart: s1Start, evaluatedThrough: day)
    }

    // MARK: Windows, written by hand

    /// Next-sprint planning from sprint 1: sprint 2, Sun 13 Jan to Sat 26 Jan, slot Next sprint.
    static let nextWindowSprint2 = PlanningWindow(
        target: PlanningTarget(mode: .planNextSprint, plannedSprintStart: s2Start),
        plannedSprint: sprint2,
        firstDay: s2Start,
        lastDay: s2Last,
        slot: .nextSprint
    )

    /// This-sprint planning in sprint 2 on `today` (day 1 or 2): today to Sat 26 Jan, slot This sprint.
    static func thisWindowSprint2(today: CalendarDay) -> PlanningWindow {
        PlanningWindow(
            target: PlanningTarget(mode: .planThisSprint, plannedSprintStart: s2Start),
            plannedSprint: sprint2,
            firstDay: today,
            lastDay: s2Last,
            slot: .thisSprint
        )
    }

    static let nextTargetSprint2 = PlanningTarget(mode: .planNextSprint, plannedSprintStart: s2Start)
    static let thisTargetSprint2 = PlanningTarget(mode: .planThisSprint, plannedSprintStart: s2Start)

    // MARK: Buckets

    static let work = F.work
    static let home = F.home
    static var allBuckets: [Bucket] { F.allBuckets }

    // MARK: Tasks

    static func task(
        _ number: Int,
        title: String,
        effort: Int = 1,
        deadline: Deadline = .someday,
        bucket: Bucket = F.work,
        status: TaskStatus = .open,
        membership: SprintMembership? = nil,
        expiredOn: CalendarDay? = nil,
        memory: PlanningMemory = .empty,
        createdAt: Date = Fixtures.utc(2030, 1, 1, 12)
    ) -> ToDoSprint.Task {
        ToDoSprint.Task(
            id: F.taskID(number),
            title: title,
            effort: F.effort(effort),
            deadline: deadline,
            bucketID: bucket.id,
            status: status,
            sprintMembership: membership,
            expiredOn: expiredOn,
            planningMemory: memory,
            createdAt: createdAt
        )
    }

    static func member(_ start: CalendarDay, carried: Int = 0) -> SprintMembership {
        SprintMembership(sprintStart: start, carriedCount: carried)
    }

    /// "Tax return", 4h, Firm, due Wed 16 Jan, Work, no sprint: a next-sprint suggestion.
    static let taxReturn = task(401, title: "Tax return", effort: 4, deadline: .firm(wed16Jan), bucket: F.work,
                                createdAt: Fixtures.utc(2030, 1, 1, 10))
    /// "Renew passport", 3h, Soft, due Wed 16 Jan, Home, no sprint; created before Tax return but Soft, so listed after it.
    static let renewPassport = task(402, title: "Renew passport", effort: 3, deadline: .soft(wed16Jan), bucket: F.home,
                                    createdAt: Fixtures.utc(2030, 1, 1, 9))
    /// "Order glasses", 2h, Soft, due Sun 27 Jan (the day after sprint 2), Home: never suggested for sprint 2.
    static let orderGlasses = task(403, title: "Order glasses", effort: 2, deadline: .soft(s3Start), bucket: F.home)
    /// "Return parcel", 1h, Soft, due Sat 12 Jan (inside sprint 1), Home, no sprint: not a next-sprint suggestion.
    static let returnParcel = task(404, title: "Return parcel", effort: 1, deadline: .soft(s1Last), bucket: F.home)
    /// "Draft report", 5h, Soft, due Tue 15 Jan, Work, This sprint (sprint 1), unfinished.
    static let draftReport = task(405, title: "Draft report", effort: 5, deadline: .soft(s2Day3), bucket: F.work,
                                  membership: member(s1Start))
    /// "Book dentist", 1h, Someday, Home, in the Next sprint section (sprint 2).
    static let bookDentist = task(406, title: "Book dentist", effort: 1, deadline: .someday, bucket: F.home,
                                  membership: member(s2Start))
    /// "Clean garage", 2h, Someday, Home, no sprint.
    static let cleanGarage = task(407, title: "Clean garage", effort: 2, deadline: .someday, bucket: F.home)

    /// The UX example set seen on the check day of sprint 1.
    static var exampleTasks: [ToDoSprint.Task] {
        [taxReturn, renewPassport, orderGlasses, returnParcel, draftReport, bookDentist, cleanGarage]
    }

    /// `task` with only its planning memory changed.
    static func with(_ task: ToDoSprint.Task, skipped: Set<CalendarDay> = [], accepted: Set<CalendarDay> = []) -> ToDoSprint.Task {
        var result = task
        result.planningMemory = PlanningMemory(skipped: skipped, accepted: accepted)
        return result
    }

    /// `task` in a sprint, with nothing else changed.
    static func with(_ task: ToDoSprint.Task, membership: SprintMembership?) -> ToDoSprint.Task {
        var result = task
        result.sprintMembership = membership
        return result
    }

    static func placed(_ task: ToDoSprint.Task, _ placement: SprintPlacement, bucket: String = "Work") -> PlacedTask {
        PlacedTask(task: task, placement: placement, bucketName: bucket)
    }

    // MARK: Graph

    struct Graph {
        let interactor: CoreInteractor
        let tasks: FakeTaskManagerForPlanning
        let buckets: FakeBucketManager
        let sprints: FakeSprintManagerForPlanning
        let day: FakeDayManagerForPlanning
        let bars: FakeTransientBarManagerForPlanning
    }

    @MainActor
    static func makeGraph(
        tasks: [ToDoSprint.Task],
        schedule: SprintSchedule? = nil,
        today: CalendarDay = checkDay,
        buckets: [Bucket]? = nil,
        assistiveTechnologyRunning: Bool = false
    ) -> Graph {
        let taskManager = FakeTaskManagerForPlanning(tasks: tasks)
        let bucketManager = FakeBucketManager(buckets: buckets ?? allBuckets, inboxSeeded: true)
        let sprintManager = FakeSprintManagerForPlanning(schedule: schedule ?? inSprint1(evaluatedThrough: today))
        let dayManager = FakeDayManagerForPlanning(today: today, now: now)
        let barManager = FakeTransientBarManagerForPlanning(assistiveTechnologyRunning: assistiveTechnologyRunning)
        let interactor = CoreInteractor(
            sprintManager: sprintManager,
            bucketManager: bucketManager,
            taskManager: taskManager,
            transientBarManager: barManager,
            dayManager: dayManager
        )
        return Graph(interactor: interactor, tasks: taskManager, buckets: bucketManager, sprints: sprintManager,
                     day: dayManager, bars: barManager)
    }
}

extension PlanningUpdate {
    /// The snapshot, or nil for `.ended`.
    var snapshot: PlanningSnapshot? {
        if case .snapshot(let snapshot) = self { return snapshot }
        return nil
    }
}
