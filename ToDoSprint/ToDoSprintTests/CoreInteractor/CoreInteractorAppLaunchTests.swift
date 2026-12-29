import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+AppLaunch (route) with fake Managers.
@MainActor
final class CoreInteractorAppLaunchTests: XCTestCase {

    func test_SP_AC1_AC4_appRoute_noSchedule_isOnboarding() async {
        // Given no schedule exists (first launch, or onboarding never confirmed);
        // When the root subscribes to the route; Then the first route is .onboarding.
        let interactor = CoreInteractor(sprintManager: FakeSprintManager(schedule: nil),
                                        dayManager: FakeDayManager(today: Fixtures.sprintOneStart))
        let recorder = StreamRecorder(interactor.appRouteUpdates())
        defer { recorder.cancel() }

        let routes = await recorder.waitForValues(1)

        XCTAssertEqual(routes.first, .onboarding)
    }

    func test_SP_AC28_appRoute_scheduleExists_isMain() async {
        // Given a schedule is stored (onboarding finished before the relaunch);
        // When the root subscribes; Then the first route is .main, onboarding is not shown again.
        let interactor = CoreInteractor(sprintManager: FakeSprintManager(schedule: Fixtures.scheduleSprintOne(evaluatedThrough: Fixtures.day(2030, 1, 3))),
                                        dayManager: FakeDayManager(today: Fixtures.day(2030, 1, 3)))
        let recorder = StreamRecorder(interactor.appRouteUpdates())
        defer { recorder.cancel() }

        let routes = await recorder.waitForValues(1)

        XCTAssertEqual(routes.first, .main)
    }

    func test_SP_AC46_appRoute_onboardingThenMain_whenFirstSprintStarts() async throws {
        // Given the route is .onboarding;
        // When the first sprint is started;
        // Then the route becomes .main directly, with nothing in between.
        let interactor = CoreInteractor(sprintManager: FakeSprintManager(schedule: nil),
                                        dayManager: FakeDayManager(today: Fixtures.sprintOneStart))
        let recorder = StreamRecorder(interactor.appRouteUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        _ = try await interactor.startFirstSprint(length: .default)
        let routes = await recorder.waitForValues(2)

        XCTAssertEqual(routes, [.onboarding, .main])
    }

    func test_appRoute_dropsEqualConsecutiveRoutes() async {
        // Stream contract (SP TSD 5.1), not an AC: equal consecutive routes are dropped.
        // Given the route is .main;
        // When the schedule changes but still exists (another sprint value);
        // Then no second .main is emitted.
        let sprintManager = FakeSprintManager(schedule: nil)
        let interactor = CoreInteractor(sprintManager: sprintManager, dayManager: FakeDayManager(today: Fixtures.sprintOneStart))
        let recorder = StreamRecorder(interactor.appRouteUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        sprintManager.setSchedule(Fixtures.firstScheduleTwoWeeks())
        _ = await recorder.waitForValues(2)
        sprintManager.setSchedule(Fixtures.scheduleSprintOne(evaluatedThrough: Fixtures.day(2030, 1, 3)))
        let routes = await recorder.waitForValues(3, timeout: .milliseconds(300))

        XCTAssertEqual(routes, [.onboarding, .main])
    }
}
