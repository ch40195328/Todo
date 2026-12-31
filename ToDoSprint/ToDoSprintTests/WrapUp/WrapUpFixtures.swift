import Foundation
@testable import ToDoSprint

/// Track A (iteration 4) test data: the check day, the card and the sprint check. Every Sprint and day is
/// written out by hand, never built through the code under test. Nothing reads the real clock.
///
/// Sprint 1 starts Sun 30 Dec 2029 (APP-FLOW example calendar, real weekdays):
/// - 1 week:  last day Sat 5 Jan 2030,  check day 6  = Fri 4 Jan
/// - 2 weeks: last day Sat 12 Jan 2030, check day 13 = Fri 11 Jan
/// - 3 weeks: last day Sat 19 Jan 2030, check day 19 = Thu 17 Jan
/// - 4 weeks: last day Sat 26 Jan 2030, check day 26 = Thu 24 Jan
/// 2-week sprint 2: Sun 13 Jan to Sat 26 Jan, check day Fri 25 Jan; sprint 3 starts Sun 27 Jan.
enum WrapUpFixtures {
    typealias F = RolloverFixtures

    static func day(_ year: Int, _ month: Int, _ day: Int) -> CalendarDay {
        CalendarDay(year: year, month: month, day: day)
    }

    // MARK: Sprints of every length from Sun 30 Dec 2029

    static let oneWeekSprint = Sprint(start: F.s1Start, length: Fixtures.weeks(1),
                                      lastDay: day(2030, 1, 5), nextSprintStart: day(2030, 1, 6))
    static let twoWeekSprint = F.sprint1
    static let threeWeekSprint = Sprint(start: F.s1Start, length: Fixtures.weeks(3),
                                        lastDay: day(2030, 1, 19), nextSprintStart: day(2030, 1, 20))
    static let fourWeekSprint = Sprint(start: F.s1Start, length: Fixtures.weeks(4),
                                       lastDay: day(2030, 1, 26), nextSprintStart: day(2030, 1, 27))

    // MARK: Key days of the 2-week sprint 1

    /// Thu 10 Jan 2030, day 12: the day before the check day.
    static let dayBeforeCheck = day(2030, 1, 10)
    /// Fri 11 Jan 2030, day 13: the check day.
    static let checkDay = day(2030, 1, 11)
    /// Sat 12 Jan 2030, day 14: the last day.
    static let lastDay = F.s1Last
    /// Sat 5 Jan 2030: a day well before the check day (where a clock set back lands).
    static let setBackDay = day(2030, 1, 5)
    /// Fri 25 Jan 2030: the check day of sprint 2.
    static let sprint2CheckDay = day(2030, 1, 25)

    /// Sprint 1 (2 weeks) evaluated through `day`.
    static func sprint1(evaluatedThrough day: CalendarDay, nextLength: SprintLength = F.twoWeeks) -> SprintSchedule {
        F.inSprint1(evaluatedThrough: day, nextLength: nextLength)
    }

    // MARK: Card memory

    static func memory(_ start: CalendarDay = F.s1Start, compact: Bool) -> WrapUpCardMemory {
        WrapUpCardMemory(sprintStart: start, isCompact: compact)
    }

    static func card(
        _ start: CalendarDay = F.s1Start,
        title: WrapUpCardTitle,
        presentation: WrapUpCardPresentation,
        unfinished: Int,
        suggestions: Int,
        startStep: WrapUpStep
    ) -> WrapUpCard {
        WrapUpCard(sprintStart: start, title: title, presentation: presentation,
                   unfinishedCount: unfinished, suggestionCount: suggestions, startStep: startStep)
    }

    // MARK: Tasks (Work unless named), created Tue 1 Jan 2030 12:00 UTC + number minutes

    /// Open, Someday, in sprint 1, never carried.
    static let callBank = F.task(1, title: "Call bank", membership: F.membership(F.s1Start))
    /// Open, Someday, in sprint 1, carried twice (Home).
    static let fixBike = F.task(2, title: "Fix bike", membership: F.membership(F.s1Start, carried: 2), bucket: F.home)
    /// Open, Soft due Fri 1 Mar 2030 (not inside the next sprint), in sprint 1.
    static let renewPassport = F.task(3, title: "Renew passport", deadline: .soft(day(2030, 3, 1)),
                                      membership: F.membership(F.s1Start), effort: 3)
    /// Done on Mon 7 Jan, in sprint 1 (the Done section).
    static let bookDentist = F.task(4, title: "Book dentist", status: .done(on: day(2030, 1, 7)),
                                    membership: F.membership(F.s1Start))
    /// Open, Someday, in sprint 1's Next sprint section, carried once.
    static let waterPlants = F.task(5, title: "Water plants", membership: F.membership(F.s2Start, carried: 1), bucket: F.home)
    /// Open, Someday, in no sprint.
    static let payRent = F.task(6, title: "Pay rent", bucket: F.home)
    /// Open, Firm due Wed 2 Jan, expired (out of every sprint).
    static let submitExpenses = F.task(7, title: "Submit expenses", deadline: .firm(day(2030, 1, 2)),
                                       expiredOn: day(2030, 1, 2))
    /// Open, Soft due Sun 20 Jan (inside the next sprint), in no sprint: a next-sprint suggestion (PL TSD 6.2).
    static let taxReturn = F.task(8, title: "Tax return", deadline: .soft(day(2030, 1, 20)))

    /// `task` with only its status changed.
    static func with(_ task: ToDoSprint.Task, status: TaskStatus) -> ToDoSprint.Task {
        var copy = task
        copy.status = status
        return copy
    }

    /// `task` with only its title changed.
    static func with(_ task: ToDoSprint.Task, title: String) -> ToDoSprint.Task {
        var copy = task
        copy.title = title
        return copy
    }

    /// `task` with only its deadline changed.
    static func with(_ task: ToDoSprint.Task, deadline: Deadline) -> ToDoSprint.Task {
        var copy = task
        copy.deadline = deadline
        return copy
    }

    static func placed(_ task: ToDoSprint.Task, _ placement: SprintPlacement, bucket: Bucket = F.work) -> PlacedTask {
        PlacedTask(task: task, placement: placement, bucketName: bucket.name)
    }

    /// A "Deleted …" undo toast that ends on the next data change (as with VoiceOver running).
    static func heldUndoBar(for task: ToDoSprint.Task) -> (TransientBar, TransientBarWindow) {
        (TransientBar(id: TransientBarID(rawValue: TasksFixtures.uuid(9_001)), kind: .undo(.deletedTask(task))),
         TransientBarWindow(timeout: nil, endsOnDataChange: true))
    }
}
