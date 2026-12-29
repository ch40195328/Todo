import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+MySprint (iteration 0 header snapshot) with fake Managers.
@MainActor
final class CoreInteractorMySprintTests: XCTestCase {

    private func firstSnapshot(schedule: SprintSchedule, today: CalendarDay) async -> MySprintSnapshot? {
        let interactor = CoreInteractor(sprintManager: FakeSprintManager(schedule: schedule),
                                        dayManager: FakeDayManager(today: today))
        let recorder = StreamRecorder(interactor.mySprintUpdates())
        defer { recorder.cancel() }
        return await recorder.waitForValues(1).first
    }

    func test_SP_AC5_mySprintSnapshot_dayFiveOfFourteen() async {
        // Given sprint 1 runs Sun 30 Dec 2029 to Sat 12 Jan 2030 and today is Thu 3 Jan;
        // When My Sprint subscribes;
        // Then the snapshot has today, the active sprint and the position Day 5 of 14, last day Sat 12 Jan.
        let today = Fixtures.day(2030, 1, 3)
        let snapshot = await firstSnapshot(schedule: Fixtures.scheduleSprintOne(evaluatedThrough: today), today: today)

        XCTAssertEqual(snapshot, MySprintSnapshot(
            today: today,
            sprint: Fixtures.twoWeekSprintOne(),
            position: SprintPosition(dayNumber: 5, lengthInDays: 14, lastDay: Fixtures.sprintOneLastDay)
        ))
    }

    func test_SP_AC5_mySprintSnapshot_rightAfterOnboarding_isDayOne() async {
        // Given sprint 1 started today Sun 30 Dec; When My Sprint subscribes; Then Day 1 of 14.
        let snapshot = await firstSnapshot(schedule: Fixtures.firstScheduleTwoWeeks(), today: Fixtures.sprintOneStart)

        XCTAssertEqual(snapshot?.position, SprintPosition(dayNumber: 1, lengthInDays: 14, lastDay: Fixtures.sprintOneLastDay))
    }

    func test_SP_AC45_mySprintSnapshot_lastDay_isDayFourteenAndSprintStillActive() async {
        // Given today is the last day, Sat 12 Jan; When My Sprint subscribes;
        // Then Day 14 of 14, last day Sat 12 Jan, and the active sprint is still sprint 1.
        let today = Fixtures.sprintOneLastDay
        let schedule = Fixtures.scheduleSprintOne(evaluatedThrough: today)
        let snapshot = await firstSnapshot(schedule: schedule, today: today)

        XCTAssertEqual(snapshot?.sprint, Fixtures.twoWeekSprintOne())
        XCTAssertEqual(snapshot?.position, SprintPosition(dayNumber: 14, lengthInDays: 14, lastDay: Fixtures.sprintOneLastDay))
    }

    func test_SP_AC11_mySprintSnapshot_showsTheOneCurrentSprint() async {
        // Given a schedule whose next length differs from the current sprint's (3 weeks next, 2 weeks now);
        // When My Sprint subscribes; Then the snapshot's sprint is exactly the schedule's current sprint, 14 days.
        let schedule = SprintSchedule(firstSprintStart: Fixtures.sprintOneStart, currentSprint: Fixtures.twoWeekSprintOne(),
                                      nextLength: Fixtures.weeks(3), previousSprintStart: nil, evaluatedThrough: Fixtures.day(2030, 1, 3))
        let snapshot = await firstSnapshot(schedule: schedule, today: Fixtures.day(2030, 1, 3))

        XCTAssertEqual(snapshot?.sprint, Fixtures.twoWeekSprintOne())
        XCTAssertEqual(snapshot?.position.lengthInDays, 14)
    }

    func test_SP_AC5_mySprintSnapshot_updatesWhenScheduleChanges() async {
        // Given My Sprint is subscribed to sprint 1;
        // When the stored schedule changes to a 1-week sprint starting Thu 3 Jan;
        // Then a new snapshot with that sprint and its position follows.
        let today = Fixtures.day(2030, 1, 3)
        let sprintManager = FakeSprintManager(schedule: Fixtures.scheduleSprintOne(evaluatedThrough: today))
        let interactor = CoreInteractor(sprintManager: sprintManager, dayManager: FakeDayManager(today: today))
        let recorder = StreamRecorder(interactor.mySprintUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        let oneWeek = Sprint(start: today, length: Fixtures.weeks(1), lastDay: Fixtures.day(2030, 1, 9), nextSprintStart: Fixtures.day(2030, 1, 10))
        sprintManager.setSchedule(SprintSchedule(firstSprintStart: today, currentSprint: oneWeek, nextLength: Fixtures.weeks(1),
                                                 previousSprintStart: nil, evaluatedThrough: today))
        let snapshots = await recorder.waitForValues(2)

        XCTAssertEqual(snapshots.count, 2)
        XCTAssertEqual(snapshots.last?.sprint, oneWeek)
        XCTAssertEqual(snapshots.last?.position, SprintPosition(dayNumber: 1, lengthInDays: 7, lastDay: Fixtures.day(2030, 1, 9)))
    }
}
