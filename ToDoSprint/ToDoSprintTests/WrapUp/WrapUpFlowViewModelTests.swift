import Foundation
import XCTest
@testable import ToDoSprint

/// WrapUpFlowViewModel (the S-03 container, SC TSD 9.2) with FakeWrapUpFlowInteractor: one stack, close on
/// every step, closing counts as dismissal (user), and the sheet closes by itself at sprint end (system).
@MainActor
final class WrapUpFlowViewModelTests: XCTestCase {
    typealias W = WrapUpFixtures
    typealias F = RolloverFixtures

    private let checkLaunch = WrapUpLaunch(sprintStart: RolloverFixtures.s1Start, rootStep: .sprintCheck)

    private func viewModel(_ launch: WrapUpLaunch? = nil) -> (WrapUpFlowViewModel, FakeWrapUpFlowInteractor) {
        let fake = FakeWrapUpFlowInteractor()
        return (WrapUpFlowViewModel(interactor: fake, launch: launch ?? checkLaunch), fake)
    }

    /// Counts how often a hosted step's `onFlowClosed` ran.
    @MainActor
    private final class Counter {
        var count = 0
    }

    func test_SC_root_isTheLaunchStep_pathEmpty() {
        // Given the card opens the flow on the check, or the More menu opens it on planning;
        // Then the root is that step and nothing is pushed.
        let (check, _) = viewModel()
        XCTAssertEqual(check.rootStep, .sprintCheck)
        XCTAssertEqual(check.path, [])
        XCTAssertFalse(check.shouldDismiss)

        let (planning, _) = viewModel(WrapUpLaunch(sprintStart: F.s1Start, rootStep: .planning(.planThisSprint)))
        XCTAssertEqual(planning.rootStep, .planning(.planThisSprint))
        XCTAssertEqual(planning.path, [])
    }

    func test_SC_push_nextPlanNextSprint_addsPlanningToTheStack() {
        // Given the check is the root; When "Next: plan next sprint" pushes planning; Then the path holds it.
        let (flow, _) = viewModel()

        flow.push(.planning(.planNextSprint))

        XCTAssertEqual(flow.path, [.planning(.planNextSprint)])
        XCTAssertEqual(flow.rootStep, .sprintCheck)
    }

    func test_SC_AC13_closeTapped_closesFlowForItsSprint_dismisses_callsEveryLiveStepOnce() async {
        // Given the check and a pushed planning step are live; When "Close" is tapped;
        // Then closeWrapUpFlow(sprint 1) is called once, each step's onFlowClosed runs once, and the sheet dismisses.
        let (flow, fake) = viewModel()
        let root = Counter()
        let pushed = Counter()
        flow.register(.sprintCheck) { root.count += 1 }
        flow.push(.planning(.planNextSprint))
        flow.register(.planning(.planNextSprint)) { pushed.count += 1 }

        await flow.closeTapped()

        XCTAssertEqual(fake.closeCalls, [F.s1Start])
        XCTAssertEqual(root.count, 1)
        XCTAssertEqual(pushed.count, 1)
        XCTAssertTrue(flow.shouldDismiss)
    }

    func test_SC_close_isIdempotent_closeThenDisappear_onlyOnce() async {
        // Given "Close" was tapped; When it is tapped again and the sheet then disappears;
        // Then closeWrapUpFlow and onFlowClosed ran only once.
        let (flow, fake) = viewModel()
        let root = Counter()
        flow.register(.sprintCheck) { root.count += 1 }

        await flow.closeTapped()
        await flow.closeTapped()
        await flow.sheetDidDisappear()

        XCTAssertEqual(fake.closeCalls.count, 1)
        XCTAssertEqual(root.count, 1)
    }

    func test_SC_AC13_swipeDown_countsAsAUserClose() async {
        // Given the sheet is swiped down (it disappears with no Close tap);
        // Then it is a user close: closeWrapUpFlow(sprint 1) once, onFlowClosed once, dismissed.
        let (flow, fake) = viewModel()
        let root = Counter()
        flow.register(.sprintCheck) { root.count += 1 }

        await flow.sheetDidDisappear()

        XCTAssertEqual(fake.closeCalls, [F.s1Start])
        XCTAssertEqual(root.count, 1)
        XCTAssertTrue(flow.shouldDismiss)
    }

    func test_SC_AC35_sprintEnds_closesByItself_withoutMarkingTheCard() async {
        // Given the flow is open and following its status; When its sprint ends (`.ended`);
        // Then the sheet dismisses, each live step's onFlowClosed runs once, and closeWrapUpFlow is not called
        // (a system close); the later disappearance adds nothing.
        let (flow, fake) = viewModel()
        let root = Counter()
        flow.register(.sprintCheck) { root.count += 1 }
        let run = BackgroundRun { await flow.start() }
        defer { run.cancel() }
        _ = await waitUntil { !fake.subscriptions.isEmpty }
        XCTAssertEqual(fake.subscriptions, [F.s1Start])
        await settle()
        XCTAssertFalse(flow.shouldDismiss, "`.open` must not close the sheet")

        fake.end()

        let dismissed = await waitUntil { flow.shouldDismiss }
        XCTAssertTrue(dismissed)
        XCTAssertEqual(root.count, 1)
        XCTAssertEqual(fake.closeCalls, [])

        await flow.sheetDidDisappear()
        XCTAssertEqual(fake.closeCalls, [])
        XCTAssertEqual(root.count, 1)
    }

    func test_SC_unregisteredStep_notCalledOnClose() async {
        // Given planning was pushed and then popped (its handler removed); When the flow is closed;
        // Then only the root's onFlowClosed runs.
        let (flow, _) = viewModel()
        let root = Counter()
        let popped = Counter()
        flow.register(.sprintCheck) { root.count += 1 }
        flow.push(.planning(.planNextSprint))
        flow.register(.planning(.planNextSprint)) { popped.count += 1 }
        flow.path = []
        flow.unregister(.planning(.planNextSprint))

        await flow.closeTapped()

        XCTAssertEqual(root.count, 1)
        XCTAssertEqual(popped.count, 0)
    }

    func test_SC_PL_closeFromPlanningRoot_closesFlowForItsSprint() async {
        // Given the More menu opened the flow on planning for sprint 1; When it is closed;
        // Then closeWrapUpFlow(sprint 1) is called (it writes nothing when no card exists) and the sheet dismisses.
        let (flow, fake) = viewModel(WrapUpLaunch(sprintStart: F.s1Start, rootStep: .planning(.planNextSprint)))

        await flow.closeTapped()

        XCTAssertEqual(fake.closeCalls, [F.s1Start])
        XCTAssertTrue(flow.shouldDismiss)
    }
}
