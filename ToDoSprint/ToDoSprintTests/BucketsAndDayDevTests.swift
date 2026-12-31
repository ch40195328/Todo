import Foundation
import Synchronization
import XCTest
@testable import ToDoSprint

/// Developer checks for Track 1 of iteration 1 (not the test-engineer's AC suite). Self-contained:
/// files in the test subfolders are not compiled into this target (opaque folders in the project).
@MainActor
final class BucketsAndDayDevTests: XCTestCase {
    private let jan3 = CalendarDay(year: 2030, month: 1, day: 3)

    func testInboxIsSeededOnceAndNeverAgain() async throws {
        let core = makeCore(failsTaskDelete: false)

        try await core.prepareForLaunch()
        let seeded = try await core.bucketManager.buckets()
        XCTAssertEqual(seeded.map(\.name), ["Inbox"])

        try await core.deleteBucket(seeded[0].id)
        try await core.prepareForLaunch()
        let afterRelaunch = try await core.bucketManager.buckets()
        XCTAssertEqual(afterRelaunch, [])
    }

    func testBucketsKeepCreationOrderWithTheSameInstant() async throws {
        let core = makeCore(failsTaskDelete: false)
        for name in ["Work", "Home", "Errands"] {
            _ = try await core.createBucket(named: name)
        }
        let names = try await core.bucketManager.buckets().map(\.name)
        XCTAssertEqual(names, ["Work", "Home", "Errands"])
    }

    func testRenameToOwnNameInOtherCaseIsAcceptedAndDuplicateIsRefused() async throws {
        let core = makeCore(failsTaskDelete: false)
        let work = try await core.createBucket(named: "work")
        _ = try await core.createBucket(named: "Home")

        let renamed = try await core.renameBucket(work.id, to: " Work ")
        XCTAssertEqual(renamed.name, "Work")
        do {
            _ = try await core.createBucket(named: "HOME")
            XCTFail("a duplicate name was accepted")
        } catch {
            XCTAssertEqual(error as? BucketNameError, .duplicate(existingName: "Home"))
        }
    }

    func testDeleteBucketRestoresTheBucketWhenTheTaskDeleteFails() async throws {
        let core = makeCore(failsTaskDelete: true)
        let work = try await core.createBucket(named: "Work")

        do {
            try await core.deleteBucket(work.id)
            XCTFail("the failed task delete was not reported")
        } catch {
            XCTAssertEqual(error as? PersistenceError, .saveFailed)
        }
        let names = try await core.bucketManager.buckets().map(\.name)
        XCTAssertEqual(names, ["Work"])
    }

    func testDayManagerEmitsANewDayWhenTheAppBecomesActive() async {
        let clock = DevClock(now: utc(2030, 1, 3, hour: 10))
        let manager = DefaultDayManager(clock: clock, timeChangeService: SilentTimeChangeService())
        var days = manager.dayUpdates().makeAsyncIterator()
        let first = await days.next()

        clock.setNow(utc(2030, 1, 4, hour: 9))
        await manager.appDidBecomeActive()
        let second = await days.next()

        XCTAssertEqual(first, jan3)
        XCTAssertEqual(second, CalendarDay(year: 2030, month: 1, day: 4))
    }

    private func makeCore(failsTaskDelete: Bool) -> CoreInteractor {
        let persistence = SwiftDataPersistenceService(inMemory: true)
        return CoreInteractor(
            sprintManager: SwiftDataSprintManager(persistence: persistence),
            bucketManager: SwiftDataBucketManager(persistence: persistence),
            taskManager: NoTasksTaskManager(failsDelete: failsTaskDelete),
            dayManager: DefaultDayManager(clock: DevClock(now: utc(2030, 1, 3, hour: 10)),
                                          timeChangeService: SilentTimeChangeService())
        )
    }

    private func utc(_ year: Int, _ month: Int, _ day: Int, hour: Int) -> Date {
        let components = DateComponents(timeZone: TimeZone(secondsFromGMT: 0), year: year, month: month, day: day, hour: hour)
        return utcCalendar.date(from: components) ?? Date(timeIntervalSince1970: 0)
    }
}

private let utcCalendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? calendar.timeZone
    return calendar
}()

/// A settable clock in UTC whose sleep never returns until cancelled.
private final class DevClock: ClockService {
    private let current: Mutex<Date>

    init(now: Date) {
        current = Mutex(now)
    }

    func setNow(_ date: Date) {
        current.withLock { $0 = date }
    }

    func now() -> Date {
        current.withLock { $0 }
    }

    var calendar: Calendar { utcCalendar }

    func sleep(for duration: Duration) async throws {
        try await _Concurrency.Task.sleep(for: .seconds(3600))
    }
}

/// No time events.
private final class SilentTimeChangeService: TimeChangeService {
    func timeChanges() -> AsyncStream<TimeChange> {
        AsyncStream { _ in }
    }
}

/// Holds no tasks (the Track 2 Manager is not merged yet); deletes can fail as a failed save would.
private final class NoTasksTaskManager: TaskManager {
    let failsDelete: Bool

    init(failsDelete: Bool) {
        self.failsDelete = failsDelete
    }

    func tasks() async throws -> [ToDoSprint.Task] { [] }
    func taskUpdates() -> AsyncStream<[ToDoSprint.Task]> { AsyncStream { $0.yield([]) } }
    func task(_ id: TaskID) async throws -> ToDoSprint.Task? { nil }
    func tasks(inBucket id: BucketID) async throws -> [ToDoSprint.Task] { [] }
    func insert(_ task: ToDoSprint.Task) async throws {}
    func update(_ task: ToDoSprint.Task) async throws {}
    func update(_ tasks: [ToDoSprint.Task]) async throws {}
    func restore(_ tasks: [ToDoSprint.Task]) async throws {}

    func delete(_ ids: [TaskID]) async throws {
        if failsDelete { throw PersistenceError.saveFailed }
    }
}
