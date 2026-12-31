import Foundation
import XCTest
@testable import ToDoSprint

/// SprintCheckViewModel (S-03a, SC TSD 9.3) with FakeSprintCheckInteractor: states, the per-row in-flight
/// guard, and save errors. Functional only (no copy or accessibility checks).
@MainActor
final class SprintCheckViewModelTests: XCTestCase {
    typealias W = WrapUpFixtures
    typealias F = RolloverFixtures

    private func snapshot(_ tasks: [ToDoSprint.Task]) -> SprintCheckUpdate {
        .snapshot(SprintCheckSnapshot(today: W.checkDay, sprintStart: F.s1Start,
                                      items: tasks.map { W.placed($0, .thisSprint, bucket: $0.bucketID == F.home.id ? F.home : F.work) }))
    }

    private func rows(_ viewModel: SprintCheckViewModel) -> [SprintCheckRowDisplay]? {
        guard case .populated(let display) = viewModel.state else { return nil }
        return display.rows
    }

    private func rowIDs(_ viewModel: SprintCheckViewModel) -> [TaskID]? {
        rows(viewModel)?.map(\.id)
    }

    private func isNothingLeft(_ viewModel: SprintCheckViewModel) -> Bool {
        if case .nothingLeft = viewModel.state { return true }
        return false
    }

    /// A started ViewModel and its fake; the caller cancels `run`.
    private func started(_ update: SprintCheckUpdate?) async -> (SprintCheckViewModel, FakeSprintCheckInteractor, BackgroundRun) {
        let fake = FakeSprintCheckInteractor(update: update)
        let viewModel = SprintCheckViewModel(interactor: fake, sprintStart: F.s1Start, locale: Fixtures.gbLocale)
        let run = BackgroundRun { await viewModel.start() }
        if update != nil {
            _ = await waitUntil { viewModel.state != .loading }
        }
        return (viewModel, fake, run)
    }

    // MARK: States (AC-3, AC-24, AC-28, AC-44)

    func test_SC_AC3_loading_thenPopulated_rowsInSnapshotOrder() async {
        // Given no update yet the state is .loading; When a snapshot with three tasks arrives;
        // Then the state is populated with one row per task, in the snapshot's order, for sprint 1.
        let (viewModel, fake, run) = await started(nil)
        defer { run.cancel() }
        XCTAssertEqual(viewModel.state, .loading)

        fake.send(snapshot([W.renewPassport, W.callBank, W.fixBike]))
        _ = await waitUntil { viewModel.state != .loading }

        XCTAssertEqual(rowIDs(viewModel), [W.renewPassport.id, W.callBank.id, W.fixBike.id])
        XCTAssertEqual(rows(viewModel)?.map(\.title), ["Renew passport", "Call bank", "Fix bike"])
        XCTAssertEqual(fake.subscriptions, [F.s1Start])
    }

    func test_SC_AC28_AC37_eachRow_offersExactlyTheThreeChoices_inOrder_noneBusy() async {
        // Given a populated check; Then every row offers Done, Carry, Send back in that order (nothing else),
        // and no row starts busy.
        let (viewModel, _, run) = await started(snapshot([W.callBank, W.fixBike]))
        defer { run.cancel() }

        for row in rows(viewModel) ?? [] {
            XCTAssertEqual(row.choices.map(\.choice), [.done, .carryToNextSprint, .sendBackToBucket])
            XCTAssertFalse(row.isBusy)
        }
        XCTAssertEqual(rows(viewModel)?.count, 2)
    }

    func test_SC_AC24_AC44_emptySnapshot_nothingLeft() async {
        // Given the check is reached with nothing undecided; Then the state is nothingLeft.
        let (viewModel, _, run) = await started(snapshot([]))
        defer { run.cancel() }

        XCTAssertTrue(isNothingLeft(viewModel), "state: \(viewModel.state)")
    }

    func test_SC_ended_stateEnded() async {
        // Given the check is shown; When its sprint ends (the stream sends .ended); Then the state is .ended.
        let (viewModel, fake, run) = await started(snapshot([W.callBank]))
        defer { run.cancel() }

        fake.end()

        let ended = await waitUntil { viewModel.state == .ended }
        XCTAssertTrue(ended, "state: \(viewModel.state)")
    }

    func test_SC_AC18_snapshotChange_rowShowsCurrentValues() async {
        // Given "Call bank" is listed; When it is renamed elsewhere (a new snapshot); Then the row shows the new title.
        let (viewModel, fake, run) = await started(snapshot([W.callBank]))
        defer { run.cancel() }

        fake.send(snapshot([W.with(W.callBank, title: "Call the bank")]))

        let updated = await waitUntil { self.rows(viewModel)?.first?.title == "Call the bank" }
        XCTAssertTrue(updated)
    }

    // MARK: Choosing (AC-5, AC-12, AC-24)

    func test_SC_AC5_choose_callsApplyChoice_forThatTaskAndSprint() async {
        // Given "Call bank" is listed; When the user taps Carry; Then applyChoice(.carry, Call bank, sprint 1) is called once.
        let (viewModel, fake, run) = await started(snapshot([W.callBank]))
        defer { run.cancel() }

        await viewModel.choose(.carryToNextSprint, for: W.callBank.id)

        XCTAssertEqual(fake.choiceCalls, [.init(choice: .carryToNextSprint, taskID: W.callBank.id, sprintStart: F.s1Start)])
        XCTAssertNil(viewModel.alert)
    }

    func test_SC_AC12_inFlight_rowBusy_doubleTapIgnored_otherRowsUsable() async {
        // Given two rows and a choice for "Call bank" still saving; Then "Call bank" is busy and in flight,
        // a second tap on it calls nothing, and "Fix bike" can still be decided.
        let (viewModel, fake, run) = await started(snapshot([W.callBank, W.fixBike]))
        defer { run.cancel() }
        fake.holdsChoices = true

        let first = _Concurrency.Task { await viewModel.choose(.done, for: W.callBank.id) }
        _ = await waitUntil { fake.heldChoiceCount == 1 }
        XCTAssertEqual(viewModel.inFlight, [W.callBank.id])
        XCTAssertEqual(rows(viewModel)?.first(where: { $0.id == W.callBank.id })?.isBusy, true)
        XCTAssertEqual(rows(viewModel)?.first(where: { $0.id == W.fixBike.id })?.isBusy, false)

        let doubleTap = _Concurrency.Task { await viewModel.choose(.carryToNextSprint, for: W.callBank.id) }
        _ = await waitUntil(timeout: .milliseconds(200)) { fake.choiceCalls.count > 1 }
        XCTAssertEqual(fake.choiceCalls.count, 1, "a second choice for a row in flight must not be sent")

        let other = _Concurrency.Task { await viewModel.choose(.sendBackToBucket, for: W.fixBike.id) }
        let otherSent = await waitUntil { fake.choiceCalls.count == 2 }
        XCTAssertTrue(otherSent)
        XCTAssertEqual(fake.choiceCalls.last, .init(choice: .sendBackToBucket, taskID: W.fixBike.id, sprintStart: F.s1Start))

        fake.releaseHeldChoices()
        _ = await first.value
        _ = await doubleTap.value
        _ = await other.value
    }

    func test_SC_AC12_success_rowStaysBusyUntilItLeaves() async {
        // Given "Call bank" is chosen Done and the call succeeds; Then it stays in flight until the next
        // snapshot no longer lists it; When that snapshot arrives the row is gone and nothing is in flight.
        let (viewModel, fake, run) = await started(snapshot([W.callBank, W.fixBike]))
        defer { run.cancel() }

        await viewModel.choose(.done, for: W.callBank.id)
        XCTAssertEqual(viewModel.inFlight, [W.callBank.id])

        fake.send(snapshot([W.fixBike]))

        let left = await waitUntil { self.rowIDs(viewModel) == [W.fixBike.id] && viewModel.inFlight.isEmpty }
        XCTAssertTrue(left, "rows: \(String(describing: rowIDs(viewModel))), in flight: \(viewModel.inFlight)")
    }

    func test_SC_AC24_lastRowLeaves_nothingLeft() async {
        // Given only "Call bank" is listed; When it is decided and the next snapshot is empty; Then nothingLeft.
        let (viewModel, fake, run) = await started(snapshot([W.callBank]))
        defer { run.cancel() }

        await viewModel.choose(.sendBackToBucket, for: W.callBank.id)
        fake.send(snapshot([]))

        let done = await waitUntil { self.isNothingLeft(viewModel) }
        XCTAssertTrue(done, "state: \(viewModel.state)")
        XCTAssertEqual(viewModel.inFlight, [])
    }

    // MARK: Save errors (AC-23)

    func test_SC_AC23_saveFails_alert_rowStays_enabled() async {
        // Given the choice for "Call bank" fails to save; Then an alert is shown, the row stays, and it is no
        // longer busy (its buttons are enabled again).
        let (viewModel, fake, run) = await started(snapshot([W.callBank, W.fixBike]))
        defer { run.cancel() }
        let before = viewModel.state
        fake.nextErrors = [PersistenceError.saveFailed]

        await viewModel.choose(.carryToNextSprint, for: W.callBank.id)

        XCTAssertNotNil(viewModel.alert)
        XCTAssertEqual(viewModel.inFlight, [])
        XCTAssertEqual(viewModel.state, before)
    }

    func test_SC_AC23_tryAgain_repeatsTheSameChoice_succeeds_alertGone() async {
        // Given a failed carry for "Call bank" showing the alert; When "Try Again" is tapped;
        // Then the same applyChoice is called again and the alert is gone.
        let (viewModel, fake, run) = await started(snapshot([W.callBank]))
        defer { run.cancel() }
        fake.nextErrors = [PersistenceError.saveFailed]
        await viewModel.choose(.carryToNextSprint, for: W.callBank.id)

        await viewModel.retryAfterAlert()

        let call = FakeSprintCheckInteractor.ChoiceCall(choice: .carryToNextSprint, taskID: W.callBank.id, sprintStart: F.s1Start)
        XCTAssertEqual(fake.choiceCalls, [call, call])
        XCTAssertNil(viewModel.alert)
    }

    func test_SC_AC23_tryAgainFailsAgain_alertShownAgain() async {
        // Given a failed choice; When "Try Again" fails too; Then the alert is shown again and the row stays.
        let (viewModel, fake, run) = await started(snapshot([W.callBank]))
        defer { run.cancel() }
        fake.nextErrors = [PersistenceError.saveFailed, PersistenceError.saveFailed]
        await viewModel.choose(.done, for: W.callBank.id)

        await viewModel.retryAfterAlert()

        XCTAssertEqual(fake.choiceCalls.count, 2)
        XCTAssertNotNil(viewModel.alert)
        XCTAssertEqual(rowIDs(viewModel), [W.callBank.id])
    }

    func test_SC_AC23_ok_closesAlert_rowStays_noRetry() async {
        // Given a failed choice showing the alert; When "OK" is tapped; Then the alert closes, the row stays,
        // and nothing more is called.
        let (viewModel, fake, run) = await started(snapshot([W.callBank]))
        defer { run.cancel() }
        fake.nextErrors = [PersistenceError.saveFailed]
        await viewModel.choose(.done, for: W.callBank.id)

        viewModel.dismissAlert()

        XCTAssertNil(viewModel.alert)
        XCTAssertEqual(fake.choiceCalls.count, 1)
        XCTAssertEqual(rowIDs(viewModel), [W.callBank.id])
        XCTAssertEqual(viewModel.inFlight, [])
    }

    func test_SC_guardErrors_areSilent_noAlert_notInFlight() async {
        // Given the choice is rejected by a guard (already decided, check no longer available, task deleted);
        // Then no alert is shown and the row is not left in flight (the stream shows the truth).
        let errors: [any Error] = [SprintCheckError.noLongerUndecided, SprintCheckError.checkNotAvailable,
                                   TaskActionError.taskNotFound]
        for error in errors {
            let (viewModel, fake, run) = await started(snapshot([W.callBank]))
            fake.nextErrors = [error]

            await viewModel.choose(.done, for: W.callBank.id)

            XCTAssertNil(viewModel.alert, "\(error)")
            XCTAssertEqual(viewModel.inFlight, [], "\(error)")
            run.cancel()
        }
    }
}
