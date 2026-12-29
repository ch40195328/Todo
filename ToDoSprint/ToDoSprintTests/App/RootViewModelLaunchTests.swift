import Foundation
import XCTest
@testable import ToDoSprint

/// RootViewModel, iteration 1 (SP TSD 8.1, 5.3): the launch alert, "Try Again", the foreground and the
/// day loop, with FakeRetryingAppLaunchInteractor. Copy from SP UX 7 / APP-FLOW Global states.
@MainActor
final class RootViewModelLaunchTests: XCTestCase {

    private var tasks: [_Concurrency.Task<Void, Never>] = []

    override func tearDown() async throws {
        for task in tasks { task.cancel() }
        tasks = []
        try await super.tearDown()
    }

    private func run(_ body: @escaping @MainActor () async -> Void) {
        tasks.append(_Concurrency.Task { await body() })
    }

    // MARK: Launch alert (SP AC-66)

    func test_SP_AC66_storeCannotOpen_routeLoadFailed_withCantOpenAlert() async {
        // Given the store cannot be opened at launch;
        let fake = FakeRetryingAppLaunchInteractor(route: .main, failuresRemaining: 1)
        let viewModel = RootViewModel(interactor: fake)

        // When the root starts;
        run { await viewModel.start() }
        let failed = await track1WaitUntil { viewModel.route == .loadFailed }

        // Then the route is .loadFailed and the alert reads "Can't open your tasks" with one button "Try Again".
        XCTAssertTrue(failed, "route is \(viewModel.route)")
        XCTAssertEqual(viewModel.launchAlert, LaunchAlertDisplay.cannotOpen)
        XCTAssertEqual(viewModel.launchAlert?.title, "Can't open your tasks")
        XCTAssertEqual(viewModel.launchAlert?.retryTitle, "Try Again")
    }

    func test_SP_AC66_alertCopy_saysNothingAboutLostData_noCancelOrOK() {
        // Given the launch alert; Then its only text is the title and the "Try Again" button:
        // no message, nothing about lost data, no Cancel or OK.
        let alert = LaunchAlertDisplay.cannotOpen
        XCTAssertEqual(alert, LaunchAlertDisplay(title: "Can't open your tasks", retryTitle: "Try Again"))
        for word in ["lost", "delete", "data", "reset"] {
            XCTAssertFalse(alert.title.lowercased().contains(word), word)
        }
        XCTAssertNotEqual(alert.retryTitle, "OK")
        XCTAssertNotEqual(alert.retryTitle, "Cancel")
    }

    func test_SP_AC66_loadFailed_doesNotFollowRoutes_noScreenBehindTheAlert() async {
        // Given the store cannot be opened; When the root starts;
        let fake = FakeRetryingAppLaunchInteractor(route: .main, failuresRemaining: 1)
        let viewModel = RootViewModel(interactor: fake)
        run { await viewModel.start() }
        _ = await track1WaitUntil { viewModel.route == .loadFailed }

        // Then it stays .loadFailed (plain launch background, no tab bar) and never subscribes to routes.
        let routed = await track1WaitUntil(timeout: .milliseconds(300)) { viewModel.route != .loadFailed }
        XCTAssertFalse(routed, "route moved to \(viewModel.route)")
        XCTAssertEqual(fake.count(.appRouteUpdates), 0)
    }

    func test_SP_AC66_launchSucceeds_noAlert() async {
        // Given the store opens; When the root starts; Then the route is .main and there is no launch alert.
        let fake = FakeRetryingAppLaunchInteractor(route: .main, failuresRemaining: 0)
        let viewModel = RootViewModel(interactor: fake)
        run { await viewModel.start() }

        let routed = await track1WaitUntil { viewModel.route == .main }

        XCTAssertTrue(routed, "route is \(viewModel.route)")
        XCTAssertNil(viewModel.launchAlert)
    }

    func test_SP_AC66_launching_noAlertYet() {
        // Given the root has not started; Then the route is .launching and there is no alert.
        let viewModel = RootViewModel(interactor: FakeRetryingAppLaunchInteractor(route: .main, failuresRemaining: 1))
        XCTAssertEqual(viewModel.route, .launching)
        XCTAssertNil(viewModel.launchAlert)
    }

    // MARK: Try Again (SP AC-66)

    func test_SP_AC66_tryAgain_succeeds_preparesAgain_thenMain_alertGone() async {
        // Given the launch alert shows and a schedule exists;
        let fake = FakeRetryingAppLaunchInteractor(route: .main, failuresRemaining: 1)
        let viewModel = RootViewModel(interactor: fake)
        run { await viewModel.start() }
        _ = await track1WaitUntil { viewModel.route == .loadFailed }

        // When the user taps "Try Again" and the store opens now;
        run { await viewModel.retryLaunch() }
        let routed = await track1WaitUntil { viewModel.route == .main }

        // Then prepareForLaunch ran again, the root continues to the main tabs and the alert is gone.
        XCTAssertTrue(routed, "route is \(viewModel.route)")
        XCTAssertEqual(fake.count(.prepareForLaunch), 2)
        XCTAssertNil(viewModel.launchAlert)
    }

    func test_SP_AC66_tryAgain_succeeds_noSchedule_continuesToOnboarding() async {
        // Given the launch alert shows on a first launch (no schedule yet);
        let fake = FakeRetryingAppLaunchInteractor(route: .onboarding, failuresRemaining: 1)
        let viewModel = RootViewModel(interactor: fake)
        run { await viewModel.start() }
        _ = await track1WaitUntil { viewModel.route == .loadFailed }

        // When "Try Again" succeeds; Then onboarding shows and the alert is gone.
        run { await viewModel.retryLaunch() }
        let routed = await track1WaitUntil { viewModel.route == .onboarding }

        XCTAssertTrue(routed, "route is \(viewModel.route)")
        XCTAssertNil(viewModel.launchAlert)
    }

    func test_SP_AC66_tryAgain_failsAgain_alertShowsAgain() async {
        // Given the launch alert shows and the store still cannot open;
        let fake = FakeRetryingAppLaunchInteractor(route: .main, failuresRemaining: 2)
        let viewModel = RootViewModel(interactor: fake)
        run { await viewModel.start() }
        _ = await track1WaitUntil { viewModel.route == .loadFailed }

        // When the user taps "Try Again";
        run { await viewModel.retryLaunch() }
        let retried = await track1WaitUntil { fake.count(.prepareForLaunch) == 2 }

        // Then it tried again, the route stays .loadFailed and the same alert is shown.
        XCTAssertTrue(retried)
        _ = await track1WaitUntil(timeout: .milliseconds(200)) { viewModel.route != .loadFailed }
        XCTAssertEqual(viewModel.route, .loadFailed)
        XCTAssertEqual(viewModel.launchAlert, .cannotOpen)
        XCTAssertEqual(fake.count(.appRouteUpdates), 0)
    }

    func test_SP_AC66_tryAgainTwice_thirdAttemptSucceeds_main() async {
        // Given two failed opens; When "Try Again" is tapped twice and the third open works;
        let fake = FakeRetryingAppLaunchInteractor(route: .main, failuresRemaining: 2)
        let viewModel = RootViewModel(interactor: fake)
        run { await viewModel.start() }
        _ = await track1WaitUntil { viewModel.route == .loadFailed }
        run { await viewModel.retryLaunch() }
        _ = await track1WaitUntil { fake.count(.prepareForLaunch) == 2 }
        _ = await track1WaitUntil { viewModel.launchAlert != nil }
        run { await viewModel.retryLaunch() }

        // Then the main tabs show.
        let routed = await track1WaitUntil { viewModel.route == .main }
        XCTAssertTrue(routed, "route is \(viewModel.route)")
        XCTAssertEqual(fake.count(.prepareForLaunch), 3)
        XCTAssertNil(viewModel.launchAlert)
    }

    // MARK: Day loop and foreground (SP AC-54, AC-55, SP TSD 5.3)

    func test_SP_AC55_start_observesDayChanges_andStillFollowsRoutes() async {
        // Given the store opens; When the root starts;
        let fake = FakeRetryingAppLaunchInteractor(route: .onboarding, failuresRemaining: 0)
        let viewModel = RootViewModel(interactor: fake)
        run { await viewModel.start() }

        // Then it runs observeDayChanges() (which never returns) and still follows the route stream.
        let observing = await track1WaitUntil { fake.count(.observeDayChanges) == 1 }
        XCTAssertTrue(observing, "observeDayChanges() was not started; calls: \(fake.calls)")
        _ = await track1WaitUntil { viewModel.route == .onboarding }
        fake.send(.main)
        let routed = await track1WaitUntil { viewModel.route == .main }
        XCTAssertTrue(routed, "route is \(viewModel.route)")
    }

    func test_SP_AC66_loadFailed_doesNotObserveDayChanges() async {
        // Given the store cannot open; When the root starts; Then the day loop is not started.
        let fake = FakeRetryingAppLaunchInteractor(route: .main, failuresRemaining: 1)
        let viewModel = RootViewModel(interactor: fake)
        run { await viewModel.start() }
        _ = await track1WaitUntil { viewModel.route == .loadFailed }

        _ = await track1WaitUntil(timeout: .milliseconds(200)) { fake.count(.observeDayChanges) > 0 }
        XCTAssertEqual(fake.count(.observeDayChanges), 0)
    }

    func test_SP_AC54_sceneBecameActive_callsAppDidBecomeActive() async {
        // Given the app is open; When the scene becomes active (back from the background);
        let fake = FakeRetryingAppLaunchInteractor(route: .main, failuresRemaining: 0)
        let viewModel = RootViewModel(interactor: fake)

        await viewModel.sceneBecameActive()

        // Then the interactor re-reads the day once.
        XCTAssertEqual(fake.count(.appDidBecomeActive), 1)
    }

    func test_SP_AC54_sceneBecameActive_twice_callsTwice_routeUnchanged() async {
        // Given the main tabs show; When the scene becomes active twice;
        let fake = FakeRetryingAppLaunchInteractor(route: .main, failuresRemaining: 0)
        let viewModel = RootViewModel(interactor: fake)
        run { await viewModel.start() }
        _ = await track1WaitUntil { viewModel.route == .main }

        await viewModel.sceneBecameActive()
        await viewModel.sceneBecameActive()

        // Then each forwards to appDidBecomeActive() and the route stays .main.
        XCTAssertEqual(fake.count(.appDidBecomeActive), 2)
        XCTAssertEqual(viewModel.route, .main)
    }
}
