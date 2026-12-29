import Foundation
import XCTest
@testable import ToDoSprint

/// RootViewModel (SP TSD 8.1, iteration 0: launching, onboarding, main) with FakeAppLaunchInteractor.
@MainActor
final class RootViewModelTests: XCTestCase {

    func test_SP_AC1_initialRoute_isLaunching() {
        // Given the app has just started; Then the route is .launching (plain launch background).
        let viewModel = RootViewModel(interactor: FakeAppLaunchInteractor(route: .onboarding))
        XCTAssertEqual(viewModel.route, .launching)
    }

    func test_SP_AC1_start_noSchedule_showsOnboarding() async {
        // Given the interactor routes to onboarding (no schedule yet); When the root starts; Then the route is .onboarding.
        let fake = FakeAppLaunchInteractor(route: .onboarding)
        let viewModel = RootViewModel(interactor: fake)

        let starting = _Concurrency.Task { await viewModel.start() }
        defer { starting.cancel() }
        let routed = await waitUntil { viewModel.route == .onboarding }

        XCTAssertTrue(routed, "route is \(viewModel.route)")
    }

    func test_SP_AC28_start_scheduleExists_showsMain() async {
        // Given a schedule exists (relaunch after onboarding); When the root starts; Then the route is .main.
        let fake = FakeAppLaunchInteractor(route: .main)
        let viewModel = RootViewModel(interactor: fake)

        let starting = _Concurrency.Task { await viewModel.start() }
        defer { starting.cancel() }
        let routed = await waitUntil { viewModel.route == .main }

        XCTAssertTrue(routed, "route is \(viewModel.route)")
    }

    func test_SP_AC46_onboardingThenMain_followsRouteStream() async {
        // Given the root shows onboarding; When the route stream emits .main (first sprint started);
        // Then the route is .main straight away.
        let fake = FakeAppLaunchInteractor(route: .onboarding)
        let viewModel = RootViewModel(interactor: fake)
        let starting = _Concurrency.Task { await viewModel.start() }
        defer { starting.cancel() }
        _ = await waitUntil { viewModel.route == .onboarding }

        fake.send(.main)
        let routed = await waitUntil { viewModel.route == .main }

        XCTAssertTrue(routed, "route is \(viewModel.route)")
    }

    func test_SP_AC1_start_preparesLaunchBeforeFollowingRoutes() async {
        // Given launch preparation has not finished; Then the route stays .launching;
        // When it finishes; Then the root subscribes to routes after it and shows onboarding.
        let fake = FakeAppLaunchInteractor(route: .onboarding)
        fake.holdsPrepareForLaunch = true
        let viewModel = RootViewModel(interactor: fake)
        let starting = _Concurrency.Task { await viewModel.start() }
        defer { starting.cancel() }

        let prepared = await waitUntil { fake.calls.contains(.prepareForLaunch) }
        XCTAssertTrue(prepared)
        XCTAssertEqual(viewModel.route, .launching)

        fake.releasePrepareForLaunch()
        let routed = await waitUntil { viewModel.route == .onboarding }

        XCTAssertTrue(routed, "route is \(viewModel.route)")
        XCTAssertEqual(fake.calls, [.prepareForLaunch, .appRouteUpdates])
    }
}
