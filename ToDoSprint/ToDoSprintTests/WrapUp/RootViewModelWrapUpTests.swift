import Foundation
import XCTest
@testable import ToDoSprint

/// RootViewModel runs the card recorder (SC TSD 6.4, SP TSD 5.3): the card is recorded whichever tab is
/// shown, even if My Sprint is never opened. FakeAppLaunchInteractor.
@MainActor
final class RootViewModelWrapUpTests: XCTestCase {

    func test_SC_AC46_start_runsTheCardRecorder_once_afterLaunch() async {
        // Given the launch succeeds (main route); When the root starts;
        // Then observeWrapUpCard() runs once, after prepareForLaunch, and the route is still followed.
        let fake = FakeAppLaunchInteractor(route: .main)
        let viewModel = RootViewModel(interactor: fake)
        let run = BackgroundRun { await viewModel.start() }
        defer { run.cancel() }

        let started = await waitUntil { fake.observeWrapUpCardCount == 1 }

        XCTAssertTrue(started, "observeWrapUpCard() was not started")
        XCTAssertEqual(fake.calls.first, .prepareForLaunch)
        _ = await waitUntil { viewModel.route == .main }
        XCTAssertEqual(viewModel.route, .main)
        XCTAssertEqual(fake.observeWrapUpCardCount, 1)
    }

    func test_SC_launchHeld_recorderNotStartedBeforeLaunchFinishes() async {
        // Given prepareForLaunch has not finished; Then the recorder has not started;
        // When it finishes; Then the recorder starts.
        let fake = FakeAppLaunchInteractor(route: .main)
        fake.holdsPrepareForLaunch = true
        let viewModel = RootViewModel(interactor: fake)
        let run = BackgroundRun { await viewModel.start() }
        defer { run.cancel() }
        _ = await waitUntil { fake.calls.contains(.prepareForLaunch) }
        await settle()
        XCTAssertEqual(fake.observeWrapUpCardCount, 0)

        fake.releasePrepareForLaunch()

        let started = await waitUntil { fake.observeWrapUpCardCount == 1 }
        XCTAssertTrue(started)
    }
}
