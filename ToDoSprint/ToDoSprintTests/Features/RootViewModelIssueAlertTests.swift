import Foundation
import XCTest
@testable import ToDoSprint

/// RootViewModel's day-evaluation issue alert (SP TSD 8.1; EX TSD 8.6, O-5 evaluation variant) with
/// FakeAppLaunchInteractor: shown on an issue, cleared when the issue clears; "Try Again" and "OK" call the
/// interactor.
@MainActor
final class RootViewModelIssueAlertTests: XCTestCase {

    private let expectedAlert = SaveErrorAlert(title: "Couldn't save", message: "Some tasks couldn't be updated for today. Try again.")

    private func started(_ fake: FakeAppLaunchInteractor) async -> (RootViewModel, _Concurrency.Task<Void, Never>) {
        let viewModel = RootViewModel(interactor: fake)
        let starting = _Concurrency.Task { await viewModel.start() }
        _ = await waitUntil { viewModel.route == .main }
        return (viewModel, starting)
    }

    func test_SP_AC36_noIssue_noAlert() async {
        // Given the app launched and there is no issue; Then issueAlert is nil.
        let fake = FakeAppLaunchInteractor(route: .main)
        let (viewModel, starting) = await started(fake)
        defer { starting.cancel() }

        let subscribed = await waitUntil { fake.issueSubscriptionCount >= 1 }

        XCTAssertTrue(subscribed, "the root does not follow dayEvaluationIssueUpdates()")
        XCTAssertNil(viewModel.issueAlert)
    }

    func test_SP_AC36_issue_showsCouldntSaveAlert_clearsWithIssue() async {
        // Given the root follows the issue stream; When .tasksNotUpdated arrives;
        // Then issueAlert is "Couldn't save" / "Some tasks couldn't be updated for today. Try again.".
        // When the issue clears (nil); Then issueAlert is nil.
        let fake = FakeAppLaunchInteractor(route: .main)
        let (viewModel, starting) = await started(fake)
        defer { starting.cancel() }
        _ = await waitUntil { fake.issueSubscriptionCount >= 1 }

        fake.sendIssue(.tasksNotUpdated)
        let shown = await waitUntil { viewModel.issueAlert == self.expectedAlert }
        XCTAssertTrue(shown, "issueAlert is \(String(describing: viewModel.issueAlert))")

        fake.sendIssue(nil)
        let cleared = await waitUntil { viewModel.issueAlert == nil }
        XCTAssertTrue(cleared)
    }

    func test_SP_AC36_issueBeforeSubscription_alertShows() async {
        // Given the issue is already set when the root starts (the launch evaluation failed);
        // When the root follows the stream; Then the alert shows.
        let fake = FakeAppLaunchInteractor(route: .main)
        fake.sendIssue(.tasksNotUpdated)
        let (viewModel, starting) = await started(fake)
        defer { starting.cancel() }

        let shown = await waitUntil { viewModel.issueAlert == self.expectedAlert }

        XCTAssertTrue(shown, "issueAlert is \(String(describing: viewModel.issueAlert))")
    }

    func test_SP_AC36_tryAgain_callsRetryDayEvaluation() async {
        // Given the alert shows; When "Try Again" is tapped; Then retryDayEvaluation() is called once, dismiss is not.
        let fake = FakeAppLaunchInteractor(route: .main)
        fake.sendIssue(.tasksNotUpdated)
        let (viewModel, starting) = await started(fake)
        defer { starting.cancel() }
        _ = await waitUntil { viewModel.issueAlert != nil }

        await viewModel.retryDayEvaluation()

        XCTAssertEqual(fake.retryDayEvaluationCount, 1)
        XCTAssertEqual(fake.dismissDayEvaluationIssueCount, 0)
    }

    func test_SP_AC36_ok_callsDismissDayEvaluationIssue() async {
        // Given the alert shows; When "OK" is tapped; Then dismissDayEvaluationIssue() is called once, retry is not.
        let fake = FakeAppLaunchInteractor(route: .main)
        fake.sendIssue(.tasksNotUpdated)
        let (viewModel, starting) = await started(fake)
        defer { starting.cancel() }
        _ = await waitUntil { viewModel.issueAlert != nil }

        await viewModel.dismissDayEvaluationIssue()

        XCTAssertEqual(fake.dismissDayEvaluationIssueCount, 1)
        XCTAssertEqual(fake.retryDayEvaluationCount, 0)
    }

    func test_SP_AC36_issueAlert_doesNotChangeRoute() async {
        // Given the main route; When the issue arrives; Then the route stays .main (the alert sits above it).
        let fake = FakeAppLaunchInteractor(route: .main)
        let (viewModel, starting) = await started(fake)
        defer { starting.cancel() }
        _ = await waitUntil { fake.issueSubscriptionCount >= 1 }

        fake.sendIssue(.tasksNotUpdated)
        _ = await waitUntil { viewModel.issueAlert != nil }

        XCTAssertEqual(viewModel.route, .main)
        XCTAssertNil(viewModel.launchAlert)
    }
}
