import Foundation
import XCTest
@testable import ToDoSprint

/// End to end below the UI: the real CoreInteractor and SwiftDataSprintManager on an in-memory store,
/// with a fake DayManager for today. No network or permission service exists in the graph (AC-26, AC-27).
@MainActor
final class OnboardingFlowIntegrationTests: XCTestCase {

    func test_SP_AC2_AC26_onboardingToMySprint_offlineInMemoryGraph() async throws {
        // Given a fresh store and today Sun 30 Dec 2029;
        // When the route is read, the default 2 weeks is accepted, and My Sprint subscribes;
        // Then onboarding, then main, and My Sprint shows sprint 1 at Day 1 of 14, last day Sat 12 Jan.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        let dayManager = FakeDayManager(today: Fixtures.sprintOneStart)
        let interactor = CoreInteractor(sprintManager: SwiftDataSprintManager(persistence: persistence), dayManager: dayManager)

        try await interactor.prepareForLaunch()
        let routes = StreamRecorder(interactor.appRouteUpdates())
        defer { routes.cancel() }
        let initialRoutes = await routes.waitForValues(1)
        XCTAssertEqual(initialRoutes, [.onboarding])

        let sprint = try await interactor.startFirstSprint(length: .default)
        XCTAssertEqual(sprint, Fixtures.twoWeekSprintOne())
        let finalRoutes = await routes.waitForValues(2)
        XCTAssertEqual(finalRoutes, [.onboarding, .main])

        let mySprint = StreamRecorder(interactor.mySprintUpdates())
        defer { mySprint.cancel() }
        let snapshot = await mySprint.waitForValues(1).first
        XCTAssertEqual(snapshot?.sprint, Fixtures.twoWeekSprintOne())
        XCTAssertEqual(snapshot?.position, SprintPosition(dayNumber: 1, lengthInDays: 14, lastDay: Fixtures.sprintOneLastDay))
    }

    func test_SP_AC28_relaunchWithinSprint_keepsSprintEndDateAndLength() async throws {
        // Given onboarding finished on Sun 30 Dec with 3 weeks;
        // When the app is reopened later that day (a new interactor and manager over the same store);
        // Then the route is .main and My Sprint shows the same sprint: Day 1 of 21, last day Sat 19 Jan.
        // (This shares one in-memory container; the real relaunch on a reopened on-disk store, including a
        // later day inside the sprint, is in OnDiskRelaunchTests.)
        let persistence = SwiftDataPersistenceService(inMemory: true)
        let firstLaunch = CoreInteractor(sprintManager: SwiftDataSprintManager(persistence: persistence),
                                         dayManager: FakeDayManager(today: Fixtures.sprintOneStart))
        try await firstLaunch.prepareForLaunch()
        let started = try await firstLaunch.startFirstSprint(length: Fixtures.weeks(3))

        let relaunch = CoreInteractor(sprintManager: SwiftDataSprintManager(persistence: persistence),
                                      dayManager: FakeDayManager(today: Fixtures.sprintOneStart))
        try await relaunch.prepareForLaunch()
        let routes = StreamRecorder(relaunch.appRouteUpdates())
        defer { routes.cancel() }
        let route = await routes.waitForValues(1).first
        XCTAssertEqual(route, .main)

        let mySprint = StreamRecorder(relaunch.mySprintUpdates())
        defer { mySprint.cancel() }
        let snapshot = await mySprint.waitForValues(1).first
        XCTAssertEqual(snapshot?.sprint, started)
        XCTAssertEqual(snapshot?.sprint.length, Fixtures.weeks(3))
        XCTAssertEqual(snapshot?.position, SprintPosition(dayNumber: 1, lengthInDays: 21, lastDay: Fixtures.day(2030, 1, 19)))
    }

    func test_SP_AC4_relaunchBeforeOnboardingFinished_showsOnboardingAgain() async throws {
        // Given the app was opened but onboarding never confirmed;
        // When it is reopened over the same store; Then the route is .onboarding again and no schedule exists.
        let persistence = SwiftDataPersistenceService(inMemory: true)
        let firstLaunch = CoreInteractor(sprintManager: SwiftDataSprintManager(persistence: persistence),
                                         dayManager: FakeDayManager(today: Fixtures.sprintOneStart))
        try await firstLaunch.prepareForLaunch()
        let firstRoutes = StreamRecorder(firstLaunch.appRouteUpdates())
        _ = await firstRoutes.waitForValues(1)
        firstRoutes.cancel()

        let sprintManager = SwiftDataSprintManager(persistence: persistence)
        let relaunch = CoreInteractor(sprintManager: sprintManager, dayManager: FakeDayManager(today: Fixtures.sprintOneStart))
        try await relaunch.prepareForLaunch()
        let routes = StreamRecorder(relaunch.appRouteUpdates())
        defer { routes.cancel() }
        let route = await routes.waitForValues(1).first

        XCTAssertEqual(route, .onboarding)
        let schedule = try await sprintManager.schedule()
        XCTAssertNil(schedule)
    }
}
