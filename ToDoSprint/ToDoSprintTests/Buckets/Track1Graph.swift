import Foundation
@testable import ToDoSprint

/// One CoreInteractor over Track 1 fake Managers. Today is Thu 3 Jan 2030, now is 3 Jan 2030 09:30 UTC.
@MainActor
struct Track1Graph {
    static let today = Track1.day(2030, 1, 3)
    static let now = Track1.utc(2030, 1, 3, 9, 30)

    let sprintManager: FakeSprintManagerForLaunch
    let bucketManager: FakeBucketManager
    let taskManager: FakeTaskManagerForBuckets
    let dayManager: FakeDayManagerWithUpdates
    let interactor: CoreInteractor

    init(
        buckets: [Bucket] = [],
        inboxSeeded: Bool = true,
        tasks: [Task] = [],
        schedule: SprintSchedule? = Track1.scheduleSprintOne(),
        today: CalendarDay = Track1Graph.today,
        now: Date = Track1Graph.now
    ) {
        sprintManager = FakeSprintManagerForLaunch(schedule: schedule)
        bucketManager = FakeBucketManager(buckets: buckets, inboxSeeded: inboxSeeded)
        taskManager = FakeTaskManagerForBuckets(tasks: tasks)
        dayManager = FakeDayManagerWithUpdates(today: today, now: now)
        interactor = CoreInteractor(
            sprintManager: sprintManager,
            bucketManager: bucketManager,
            taskManager: taskManager,
            dayManager: dayManager
        )
    }
}
