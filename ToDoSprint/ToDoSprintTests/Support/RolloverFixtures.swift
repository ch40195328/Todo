import Foundation
@testable import ToDoSprint

/// Track A (iteration 3) test data: day evaluation and rollover. APP-FLOW example calendar placed in
/// 2029/2030 so the weekdays are real. Every Sprint is written out by hand (start, last day, next start),
/// never built through the code under test. Nothing reads the real clock.
///
/// 2-week sprints from Sun 30 Dec 2029:
/// - sprint 1: Sun 30 Dec 2029 to Sat 12 Jan 2030
/// - sprint 2: Sun 13 Jan to Sat 26 Jan
/// - sprint 3: Sun 27 Jan to Sat 9 Feb
/// - sprint 4: Sun 10 Feb to Sat 23 Feb
enum RolloverFixtures {
    static func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
        CalendarDay(year: year, month: month, day: day)
    }

    static let twoWeeks = Fixtures.weeks(2)
    static let threeWeeks = Fixtures.weeks(3)

    /// Sun 30 Dec 2029.
    static let s1Start = day(2029, 12, 30)
    /// Sat 12 Jan 2030.
    static let s1Last = day(2030, 1, 12)
    /// Sun 13 Jan 2030.
    static let s2Start = day(2030, 1, 13)
    /// Sat 26 Jan 2030.
    static let s2Last = day(2030, 1, 26)
    /// Sun 27 Jan 2030.
    static let s3Start = day(2030, 1, 27)
    /// Sat 9 Feb 2030.
    static let s3Last = day(2030, 2, 9)
    /// Sun 10 Feb 2030.
    static let s4Start = day(2030, 2, 10)

    static let sprint1 = Sprint(start: s1Start, length: twoWeeks, lastDay: s1Last, nextSprintStart: s2Start)
    static let sprint2 = Sprint(start: s2Start, length: twoWeeks, lastDay: s2Last, nextSprintStart: s3Start)
    static let sprint3 = Sprint(start: s3Start, length: twoWeeks, lastDay: s3Last, nextSprintStart: s4Start)

    /// Sprint 1 (never rolled over), evaluated through `day`.
    static func inSprint1(evaluatedThrough day: CalendarDay, nextLength: SprintLength = twoWeeks) -> SprintSchedule {
        SprintSchedule(firstSprintStart: s1Start, currentSprint: sprint1, nextLength: nextLength,
                       previousSprintStart: nil, evaluatedThrough: day)
    }

    /// Sprint 2 after the rollover from sprint 1.
    static func inSprint2(evaluatedThrough day: CalendarDay) -> SprintSchedule {
        SprintSchedule(firstSprintStart: s1Start, currentSprint: sprint2, nextLength: twoWeeks,
                       previousSprintStart: s1Start, evaluatedThrough: day)
    }

    /// Sprint 3 reached straight from sprint 1 (sprint 2 passed unseen).
    static func inSprint3AfterMissingSprint2(evaluatedThrough day: CalendarDay) -> SprintSchedule {
        SprintSchedule(firstSprintStart: s1Start, currentSprint: sprint3, nextLength: twoWeeks,
                       previousSprintStart: s1Start, evaluatedThrough: day)
    }

    // MARK: Buckets and tasks

    static let work = TasksFixtures.work
    static let home = TasksFixtures.home

    static func membership(_ start: CalendarDay, carried count: Int = 0) -> SprintMembership {
        SprintMembership(sprintStart: start, carriedCount: count)
    }

    /// An open task in Work, created Tue 1 Jan 2030 12:00 UTC plus `number` minutes (a stable order).
    static func task(
        _ number: Int,
        title: String,
        deadline: Deadline = .someday,
        status: TaskStatus = .open,
        membership: SprintMembership? = nil,
        expiredOn: CalendarDay? = nil,
        bucket: Bucket = work,
        effort points: Int = 1
    ) -> ToDoSprint.Task {
        ToDoSprint.Task(
            id: TasksFixtures.taskID(number),
            title: title,
            effort: TasksFixtures.effort(points),
            deadline: deadline,
            bucketID: bucket.id,
            status: status,
            sprintMembership: membership,
            expiredOn: expiredOn,
            createdAt: Fixtures.utc(2030, 1, 1, 12, number)
        )
    }

    /// `task` with only its membership changed.
    static func with(_ task: ToDoSprint.Task, membership: SprintMembership?) -> ToDoSprint.Task {
        var copy = task
        copy.sprintMembership = membership
        return copy
    }
}
