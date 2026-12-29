import Foundation
import SwiftData
import XCTest
@testable import ToDoSprint

/// A real relaunch (SP TSD 10 "relaunch on an on-disk temporary store", AC-28, AC-4):
/// the first launch and the relaunch each build their OWN `SwiftDataPersistenceService(storeURL:)`,
/// Manager and CoreInteractor over the same temporary file, so nothing is shared but the file.
/// Today comes from `FakeDayManager`; the real clock is never read. Temp files are removed after each test.
@MainActor
final class OnDiskRelaunchTests: XCTestCase {

    // MARK: Helpers

    /// A store URL inside a fresh temporary directory that is deleted when the test ends.
    private func makeStoreURL() throws -> URL {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("TodoSprintTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: directory)
        }
        return directory.appendingPathComponent("TodoSprint.store")
    }

    /// The first launch: its own service, manager and interactor, released when this returns.
    private func firstLaunchStartsSprint(storeURL: URL, today: CalendarDay, length: SprintLength) async throws -> Sprint {
        let persistence = SwiftDataPersistenceService(storeURL: storeURL)
        let interactor = CoreInteractor(sprintManager: SwiftDataSprintManager(persistence: persistence),
                                        dayManager: FakeDayManager(today: today))
        try await interactor.prepareForLaunch()
        return try await interactor.startFirstSprint(length: length)
    }

    /// A relaunch: a NEW service, manager and interactor over the same file.
    private func relaunch(storeURL: URL, today: CalendarDay) async throws -> CoreInteractor {
        let persistence = SwiftDataPersistenceService(storeURL: storeURL)
        let interactor = CoreInteractor(sprintManager: SwiftDataSprintManager(persistence: persistence),
                                        dayManager: FakeDayManager(today: today))
        try await interactor.prepareForLaunch()
        return interactor
    }

    // MARK: On-disk persistence

    func test_SP_AC28_onDiskStore_containerOpens_storeFileExists() throws {
        // Given a temporary store URL with no file yet;
        // When the persistence service opens its container;
        // Then the container opens, the service is not in memory, and the store file exists at that URL.
        let storeURL = try makeStoreURL()
        XCTAssertFalse(FileManager.default.fileExists(atPath: storeURL.path))
        let persistence = SwiftDataPersistenceService(storeURL: storeURL)

        _ = try persistence.container()

        XCTAssertFalse(persistence.inMemory)
        XCTAssertEqual(persistence.storeURL, storeURL)
        XCTAssertTrue(FileManager.default.fileExists(atPath: storeURL.path), "no store file at \(storeURL.path)")
    }

    func test_SP_AC28_onDiskStore_isNotShared_withAnotherURL() async throws {
        // Given a schedule stored in one file;
        // When a service opens a different temporary file;
        // Then that store has no schedule (the URL picks the store; nothing comes from a shared default store).
        let storedURL = try makeStoreURL()
        let otherURL = try makeStoreURL()
        _ = try await SwiftDataSprintManager(persistence: SwiftDataPersistenceService(storeURL: storedURL))
            .startFirstSprint(Fixtures.firstScheduleTwoWeeks())

        let other = try await SwiftDataSprintManager(persistence: SwiftDataPersistenceService(storeURL: otherURL)).schedule()

        XCTAssertNil(other)
    }

    // MARK: Manager-level relaunch (AC-28)

    func test_SP_AC28_relaunchOnDisk_newServiceAndManager_readTheSchedule() async throws {
        // Given the first sprint was stored by one service and manager;
        // When a NEW service and a NEW manager open the same file;
        // Then the same schedule is read back: sprint 1 Sun 30 Dec 2029 to Sat 12 Jan 2030, 2 weeks.
        let storeURL = try makeStoreURL()
        do {
            let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
            _ = try await manager.startFirstSprint(Fixtures.firstScheduleTwoWeeks())
        }

        let reopened = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
        let stored = try await reopened.schedule()

        XCTAssertEqual(stored, Fixtures.firstScheduleTwoWeeks())
        XCTAssertEqual(stored?.currentSprint.lastDay, Fixtures.sprintOneLastDay)
        XCTAssertEqual(stored?.currentSprint.nextSprintStart, Fixtures.sprintTwoStart)
        XCTAssertEqual(stored?.nextLength, Fixtures.weeks(2))
    }

    // MARK: Interactor-level relaunch (AC-28, AC-4)

    func test_SP_AC28_relaunchOnDisk_sameDay_routesMain_keepsSprintEndDateAndLength() async throws {
        // Given onboarding finished on Sun 30 Dec 2029 with 3 weeks (stored on disk);
        // When the app is relaunched the same day (new service, manager and interactor);
        // Then the route is .main and My Sprint shows the same sprint: Day 1 of 21, last day Sat 19 Jan.
        let storeURL = try makeStoreURL()
        let started = try await firstLaunchStartsSprint(storeURL: storeURL, today: Fixtures.sprintOneStart,
                                                        length: Fixtures.weeks(3))
        let threeWeeks = Sprint(start: Fixtures.sprintOneStart, length: Fixtures.weeks(3),
                                lastDay: Fixtures.day(2030, 1, 19), nextSprintStart: Fixtures.day(2030, 1, 20))
        XCTAssertEqual(started, threeWeeks)

        let interactor = try await relaunch(storeURL: storeURL, today: Fixtures.sprintOneStart)
        let routes = StreamRecorder(interactor.appRouteUpdates())
        defer { routes.cancel() }
        let route = await routes.waitForValues(1).first
        XCTAssertEqual(route, .main)

        let mySprint = StreamRecorder(interactor.mySprintUpdates())
        defer { mySprint.cancel() }
        let snapshot = await mySprint.waitForValues(1).first
        XCTAssertEqual(snapshot?.sprint, threeWeeks)
        XCTAssertEqual(snapshot?.position, SprintPosition(dayNumber: 1, lengthInDays: 21, lastDay: Fixtures.day(2030, 1, 19)))
    }

    func test_SP_AC28_relaunchOnDisk_laterDayInsideSprint_positionFromStoredStart() async throws {
        // Given onboarding finished on Sun 30 Dec 2029 with 3 weeks (stored on disk);
        // When the app is relaunched on Thu 3 Jan 2030 (new service, manager and interactor);
        // Then My Sprint shows the stored sprint, not one starting today: Day 5 of 21, last day Sat 19 Jan.
        let storeURL = try makeStoreURL()
        _ = try await firstLaunchStartsSprint(storeURL: storeURL, today: Fixtures.sprintOneStart, length: Fixtures.weeks(3))
        let threeWeeks = Sprint(start: Fixtures.sprintOneStart, length: Fixtures.weeks(3),
                                lastDay: Fixtures.day(2030, 1, 19), nextSprintStart: Fixtures.day(2030, 1, 20))

        let interactor = try await relaunch(storeURL: storeURL, today: Fixtures.day(2030, 1, 3))
        let routes = StreamRecorder(interactor.appRouteUpdates())
        defer { routes.cancel() }
        let route = await routes.waitForValues(1).first
        XCTAssertEqual(route, .main)

        let mySprint = StreamRecorder(interactor.mySprintUpdates())
        defer { mySprint.cancel() }
        let snapshot = await mySprint.waitForValues(1).first
        XCTAssertEqual(snapshot?.today, Fixtures.day(2030, 1, 3))
        XCTAssertEqual(snapshot?.sprint, threeWeeks)
        XCTAssertEqual(snapshot?.position, SprintPosition(dayNumber: 5, lengthInDays: 21, lastDay: Fixtures.day(2030, 1, 19)))
    }

    func test_SP_AC28_AC5_relaunchOnDisk_laterDay_mySprintHeaderReadsDay5Of14() async throws {
        // Given onboarding finished on Sun 30 Dec 2029 with the default 2 weeks (stored on disk);
        // When the app is relaunched on Thu 3 Jan 2030 and My Sprint loads over the real interactor (en_GB);
        // Then the header reads "Day 5 of 14, last day Sat 12 Jan" and VoiceOver "Day 5 of 14, last day Saturday 12 January".
        let storeURL = try makeStoreURL()
        _ = try await firstLaunchStartsSprint(storeURL: storeURL, today: Fixtures.sprintOneStart, length: .default)

        let interactor = try await relaunch(storeURL: storeURL, today: Fixtures.day(2030, 1, 3))
        let viewModel = MySprintViewModel(interactor: interactor, locale: Fixtures.gbLocale)
        let loading = _Concurrency.Task { await viewModel.load() }
        defer { loading.cancel() }
        let loaded = await waitUntil(timeout: .seconds(5)) { viewModel.state != .loading }
        XCTAssertTrue(loaded, "My Sprint never loaded")

        guard case .loaded(let display) = viewModel.state else { return XCTFail("not loaded: \(viewModel.state)") }
        XCTAssertEqual(display.header.positionText, "Day 5 of 14, last day Sat 12 Jan")
        XCTAssertEqual(display.header.accessibilityLabel, "Day 5 of 14, last day Saturday 12 January")
    }

    func test_SP_AC4_relaunchOnDisk_beforeOnboardingFinished_routesOnboarding() async throws {
        // Given the app was opened on disk but onboarding was never confirmed;
        // When it is relaunched (new service, manager and interactor);
        // Then the route is .onboarding again and no schedule exists.
        let storeURL = try makeStoreURL()
        do {
            let firstLaunch = try await relaunch(storeURL: storeURL, today: Fixtures.sprintOneStart)
            let routes = StreamRecorder(firstLaunch.appRouteUpdates())
            _ = await routes.waitForValues(1)
            routes.cancel()
        }

        let sprintManager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(storeURL: storeURL))
        let interactor = CoreInteractor(sprintManager: sprintManager, dayManager: FakeDayManager(today: Fixtures.sprintOneStart))
        try await interactor.prepareForLaunch()
        let routes = StreamRecorder(interactor.appRouteUpdates())
        defer { routes.cancel() }
        let route = await routes.waitForValues(1).first

        XCTAssertEqual(route, .onboarding)
        let schedule = try await sprintManager.schedule()
        XCTAssertNil(schedule)
    }
}
