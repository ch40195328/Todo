import Foundation
@testable import ToDoSprint

/// CoreInteractor over the Track A fakes for the day-evaluation tests (SP TSD 5.4, 10).
/// One shared event log records the order of the schedule and task writes.
@MainActor
struct DayEvaluationRig {
    typealias F = RolloverFixtures

    let log: FakeEventLog
    let sprints: FakeSprintManager
    let buckets: FakeBucketManager
    let tasks: FakeTaskManager
    let bars: FakeTransientBarManager
    let day: FakeDayManager
    let interactor: CoreInteractor

    init(schedule: SprintSchedule?, tasks: [ToDoSprint.Task] = [], today: CalendarDay,
         buckets: [Bucket] = [RolloverFixtures.work, RolloverFixtures.home]) {
        let log = FakeEventLog()
        self.log = log
        self.sprints = FakeSprintManager(schedule: schedule, eventLog: log)
        self.buckets = FakeBucketManager(buckets: buckets, inboxSeeded: true)
        self.tasks = FakeTaskManager(tasks: tasks, eventLog: log)
        self.bars = FakeTransientBarManager()
        self.day = FakeDayManager(today: today, now: Fixtures.utc(today.year, today.month, today.day, 0, 0))
        self.interactor = CoreInteractor(
            sprintManager: sprints,
            bucketManager: self.buckets,
            taskManager: self.tasks,
            transientBarManager: bars,
            dayManager: day
        )
    }

    func stored(_ task: ToDoSprint.Task) -> ToDoSprint.Task? {
        tasks.storedTask(task.id)
    }
}

/// Example tasks for the day evaluation, around the rollover from sprint 1 to sprint 2 (Sun 13 Jan 2030).
enum DayEvaluationTasks {
    typealias F = RolloverFixtures

    /// Open, in sprint 1, never carried.
    static let callBank = F.task(1, title: "Call bank", membership: F.membership(F.s1Start))
    /// Open, in sprint 1's Next sprint section.
    static let renewPassport = F.task(2, title: "Renew passport", deadline: .soft(F.day(2030, 3, 1)), membership: F.membership(F.s2Start))
    /// Done on Sat 5 Jan in sprint 1 (the Done section).
    static let bookDentist = F.task(3, title: "Book dentist", status: .done(on: F.day(2030, 1, 5)), membership: F.membership(F.s1Start))
    /// Open, in no sprint.
    static let waterPlants = F.task(4, title: "Water plants", bucket: F.home)
    /// Done while in no sprint.
    static let payRent = F.task(5, title: "Pay rent", status: .done(on: F.day(2030, 1, 4)), bucket: F.home)
    /// Open, Firm due Sat 12 Jan (sprint 1's last day), in sprint 1: expires on Sun 13 Jan.
    static let fileTaxes = F.task(6, title: "File taxes", deadline: .firm(F.s1Last), membership: F.membership(F.s1Start, carried: 1))
    /// Open, carried twice, in sprint 1.
    static let fixBike = F.task(7, title: "Fix bike", membership: F.membership(F.s1Start, carried: 2), bucket: F.home)

    /// `fileTaxes` once expired (EX TSD 6.1): expiredOn = its deadline day, out of every sprint, still open.
    static var fileTaxesExpired: ToDoSprint.Task {
        var task = fileTaxes
        task.expiredOn = F.s1Last
        task.sprintMembership = nil
        return task
    }
}
