import Foundation
import XCTest
@testable import ToDoSprint

/// `PlanningViewModel` (PL TSD 8.1, 8.2) with `FakeSprintPlanningInteractor`; dates in en_GB. Functional
/// only: which rows and state show, which intents reach the interactor, the in-flight guard, the save-error
/// alert and its retry, the ended state, and the empty states.
@MainActor
final class PlanningViewModelTests: XCTestCase {

    private typealias P = PlanningFixtures

    @MainActor
    private final class CloseCounter {
        var count = 0
    }

    private struct Rig {
        let viewModel: PlanningViewModel
        let interactor: FakeSprintPlanningInteractor
        let closes: CloseCounter
        let run: _Concurrency.Task<Void, Never>
    }

    private func makeRig(mode: PlanningEntry = .planNextSprint) async -> Rig {
        let interactor = FakeSprintPlanningInteractor()
        let closes = CloseCounter()
        let viewModel = PlanningViewModel(interactor: interactor, mode: mode, closeFlow: { closes.count += 1 }, locale: Fixtures.gbLocale)
        let run = _Concurrency.Task { await viewModel.start() }
        addTeardownBlock { run.cancel() }
        _ = await waitUntil { !interactor.subscribedModes.isEmpty }
        return Rig(viewModel: viewModel, interactor: interactor, closes: closes, run: run)
    }

    private func nextSnapshot(
        _ suggestions: [PlacedTask],
        total: EffortTotal = EffortTotal(hours: 1, includesOpenEnded: false),
        handled: Bool = false,
        anyTask: Bool = true
    ) -> PlanningSnapshot {
        PlanningSnapshot(today: P.checkDay, window: P.nextWindowSprint2, suggestions: suggestions, total: total,
                         hasHandledSuggestions: handled, hasAnyTask: anyTask)
    }

    private func thisSnapshot(_ suggestions: [PlacedTask], total: EffortTotal = .zero) -> PlanningSnapshot {
        PlanningSnapshot(today: P.s2Start, window: P.thisWindowSprint2(today: P.s2Start), suggestions: suggestions, total: total,
                         hasHandledSuggestions: false, hasAnyTask: true)
    }

    private var exampleSuggestions: [PlacedTask] {
        [P.placed(P.taxReturn, .none, bucket: "Work"), P.placed(P.renewPassport, .none, bucket: "Home")]
    }

    private func display(_ viewModel: PlanningViewModel) -> PlanningDisplay? {
        if case .loaded(let display) = viewModel.state { return display }
        return nil
    }

    private func rows(_ viewModel: PlanningViewModel) -> [SuggestionRowDisplay]? {
        if case .suggestions(let rows)? = display(viewModel)?.content { return rows }
        return nil
    }

    /// Sends a snapshot and waits until the ViewModel shows rows with exactly these ids (or a non-list state).
    private func load(_ rig: Rig, _ snapshot: PlanningSnapshot) async {
        rig.interactor.send(.snapshot(snapshot))
        let ids = snapshot.suggestions.map(\.task.id)
        _ = await waitUntil {
            guard let display = self.display(rig.viewModel) else { return false }
            if case .suggestions(let rows) = display.content { return rows.map(\.id) == ids }
            return ids.isEmpty
        }
    }

    // MARK: Loading and rows (AC-1, AC-5, AC-22)

    func test_PL_loading_untilTheFirstSnapshot_subscribesForItsMode() async {
        // Given a next-sprint planning ViewModel that started; When no snapshot arrived yet;
        // Then the state is loading, no target is set, and it follows `planningUpdates(for: .planNextSprint)`.
        let rig = await makeRig()

        XCTAssertEqual(rig.viewModel.state, .loading)
        XCTAssertNil(rig.viewModel.target)
        XCTAssertEqual(rig.interactor.subscribedModes, [.planNextSprint])
    }

    func test_PL_AC1_AC22_loaded_rowsInSnapshotOrder_targetSetFromTheFirstSnapshot() async {
        // Given a snapshot with Tax return then Renew passport;
        // When it arrives;
        // Then the rows are Tax return then Renew passport, none busy, and the target is (next, Sun 13 Jan).
        let rig = await makeRig()

        await load(rig, nextSnapshot(exampleSuggestions))

        XCTAssertEqual(rows(rig.viewModel)?.map(\.id), [P.taxReturn.id, P.renewPassport.id])
        XCTAssertEqual(rows(rig.viewModel)?.map(\.isBusy), [false, false])
        XCTAssertEqual(rig.viewModel.target, P.nextTargetSprint2)
    }

    func test_PL_AC5_row_showsTitleEffortTypeDateBucket_firmLabelOnlyForFirm() async {
        // Given Tax return (4h, Firm, Wed 16 Jan, Work) and Renew passport (3h, Soft, Wed 16 Jan, Home);
        // When the rows are shown;
        // Then each row carries its title, and its meta line has its effort, type, date and bucket;
        // Tax return has the Firm label, Renew passport has none.
        let rig = await makeRig()

        await load(rig, nextSnapshot(exampleSuggestions))

        let shown = rows(rig.viewModel) ?? []
        XCTAssertEqual(shown.map(\.title), ["Tax return", "Renew passport"])
        if let tax = shown.first {
            for part in ["4h", "Firm", "Wed 16 Jan", "Work"] {
                XCTAssertTrue(tax.metaText.contains(part), "Tax return meta \"\(tax.metaText)\" lacks \(part)")
            }
            XCTAssertNotNil(tax.firmLabel)
        }
        if shown.count == 2 {
            let passport = shown[1]
            for part in ["3h", "Soft", "Wed 16 Jan", "Home"] {
                XCTAssertTrue(passport.metaText.contains(part), "Renew passport meta \"\(passport.metaText)\" lacks \(part)")
            }
            XCTAssertNil(passport.firmLabel)
        }
    }

    func test_PL_AC18_liveUpdate_rowLeavesWhenTheSnapshotDropsIt() async {
        // Given rows Tax return and Renew passport;
        // When a new snapshot lists only Renew passport (Tax return deleted elsewhere);
        // Then only Renew passport is shown.
        let rig = await makeRig()
        await load(rig, nextSnapshot(exampleSuggestions))

        await load(rig, nextSnapshot([P.placed(P.renewPassport, .none, bucket: "Home")]))

        XCTAssertEqual(rows(rig.viewModel)?.map(\.id), [P.renewPassport.id])
    }

    func test_PL_AC25_total_shownWithPlusForOpenEnded_andZero() async {
        // Given a snapshot with an 11h total that includes a 10h task, then one with 0h;
        // When each is shown;
        // Then the total reads 11h with the "+", then 0h.
        let rig = await makeRig()

        await load(rig, nextSnapshot(exampleSuggestions, total: EffortTotal(hours: 11, includesOpenEnded: true)))
        let plus = display(rig.viewModel)?.summary?.totalText ?? ""
        XCTAssertTrue(plus.contains("11h+"), plus)

        rig.interactor.send(.snapshot(nextSnapshot([P.placed(P.taxReturn, .none)], total: .zero)))
        _ = await waitUntil { self.rows(rig.viewModel)?.count == 1 }
        let zero = display(rig.viewModel)?.summary?.totalText ?? ""
        XCTAssertTrue(zero.contains("0h"), zero)
        XCTAssertFalse(zero.contains("+"), zero)
    }

    // MARK: Picker slot (AC-9, AC-37)

    func test_PL_AC9_pickerSlot_nextMode_isNextSprint_addOtherTasksPresentsThePicker() async {
        // Given next-sprint planning loaded;
        // When "Add other tasks" is chosen;
        // Then the picker is presented and its fixed slot is Next sprint.
        let rig = await makeRig()
        await load(rig, nextSnapshot(exampleSuggestions))

        rig.viewModel.addOtherTasks()

        XCTAssertTrue(rig.viewModel.isPickerPresented)
        XCTAssertEqual(display(rig.viewModel)?.pickerSlot, .nextSprint)
        XCTAssertEqual(display(rig.viewModel)?.showsAddOtherTasks, true)
    }

    func test_PL_AC37_pickerSlot_thisMode_isThisSprint() async {
        // Given this-sprint planning loaded on day 1 of sprint 2;
        // When the display is read;
        // Then the picker's fixed slot is This sprint, and the target is (this, Sun 13 Jan).
        let rig = await makeRig(mode: .planThisSprint)

        await load(rig, thisSnapshot([P.placed(P.taxReturn, .none)]))

        XCTAssertEqual(display(rig.viewModel)?.pickerSlot, .thisSprint)
        XCTAssertEqual(rig.viewModel.target, P.thisTargetSprint2)
        XCTAssertEqual(rig.interactor.subscribedModes, [.planThisSprint])
    }

    func test_PL_AC9_pickerDidAdd_queuesTheAnnouncementForTheNextSnapshot() async {
        // Given next-sprint planning loaded;
        // When the picker reports 2 tasks added and the next snapshot arrives;
        // Then an announcement about the 2 tasks added to the next sprint is pending.
        let rig = await makeRig()
        await load(rig, nextSnapshot(exampleSuggestions))

        rig.viewModel.pickerDidAdd(count: 2)
        await load(rig, nextSnapshot([P.placed(P.renewPassport, .none, bucket: "Home")], total: EffortTotal(hours: 7, includesOpenEnded: false)))

        let announcement = rig.viewModel.pendingAnnouncement ?? ""
        XCTAssertTrue(announcement.contains("2 tasks added to next sprint"), announcement)
    }

    // MARK: Empty states (AC-14, AC-30, AC-41; PL 3.6)

    func test_PL_AC14_nothingDue_showsNothingDue_withAddOtherTasks_andTheSummary() async {
        // Given a snapshot with no suggestion, nothing handled, tasks existing;
        // When it is shown;
        // Then the content is "nothing due", "Add other tasks" is offered and the summary stays.
        let rig = await makeRig()

        await load(rig, nextSnapshot([]))

        guard case .nothingDue? = display(rig.viewModel)?.content else {
            return XCTFail("expected nothingDue, got \(String(describing: display(rig.viewModel)?.content))")
        }
        XCTAssertEqual(display(rig.viewModel)?.showsAddOtherTasks, true)
        XCTAssertNotNil(display(rig.viewModel)?.summary)
    }

    func test_PL_AC41_allHandled_showsAllHandled_withAddOtherTasks() async {
        // Given a snapshot with no suggestion and something handled;
        // When it is shown;
        // Then the content is "all handled" and "Add other tasks" is still offered.
        let rig = await makeRig()

        await load(rig, nextSnapshot([], handled: true))

        guard case .allHandled? = display(rig.viewModel)?.content else {
            return XCTFail("expected allHandled, got \(String(describing: display(rig.viewModel)?.content))")
        }
        XCTAssertEqual(display(rig.viewModel)?.showsAddOtherTasks, true)
    }

    func test_PL_AC30_noTasksAtAll_showsNoTasks_noSummary_noAddOtherTasks() async {
        // Given a snapshot where no task exists anywhere (even if a stale handled flag is set);
        // When it is shown;
        // Then the content is "no tasks", with no summary and no "Add other tasks" (nothing to create here).
        let rig = await makeRig()

        await load(rig, nextSnapshot([], total: .zero, handled: true, anyTask: false))

        guard case .noTasks? = display(rig.viewModel)?.content else {
            return XCTFail("expected noTasks, got \(String(describing: display(rig.viewModel)?.content))")
        }
        XCTAssertNil(display(rig.viewModel)?.summary)
        XCTAssertEqual(display(rig.viewModel)?.showsAddOtherTasks, false)
    }

    func test_PL_suggestionsWinOverHandled() async {
        // Given a snapshot with one suggestion and something handled;
        // When it is shown;
        // Then the suggestion row is shown (not "all handled").
        let rig = await makeRig()

        await load(rig, nextSnapshot([P.placed(P.taxReturn, .none)], handled: true))

        XCTAssertEqual(rows(rig.viewModel)?.map(\.id), [P.taxReturn.id])
    }

    // MARK: Add and Skip intents (AC-6, AC-7, AC-23, AC-24)

    func test_PL_AC6_add_callsAcceptForTheTarget() async {
        // Given rows loaded; When Add is chosen on Tax return;
        // Then `acceptSuggestion(Tax return, for: (next, Sun 13 Jan))` is called once and nothing else.
        let rig = await makeRig()
        await load(rig, nextSnapshot(exampleSuggestions))

        await rig.viewModel.add(P.taxReturn.id)

        XCTAssertEqual(rig.interactor.calls, [.accept(P.taxReturn.id, P.nextTargetSprint2)])
        XCTAssertNil(rig.viewModel.alert)
        XCTAssertEqual(rig.viewModel.inFlight, [])
    }

    func test_PL_AC7_skip_callsSkipForTheTarget() async {
        // Given rows loaded; When Skip is chosen on Renew passport;
        // Then `skipSuggestion(Renew passport, for: (next, Sun 13 Jan))` is called once.
        let rig = await makeRig()
        await load(rig, nextSnapshot(exampleSuggestions))

        await rig.viewModel.skip(P.renewPassport.id)

        XCTAssertEqual(rig.interactor.calls, [.skip(P.renewPassport.id, P.nextTargetSprint2)])
    }

    func test_PL_rowStaysUntilTheStreamDropsIt() async {
        // Given rows loaded; When Add on Tax return succeeds but no new snapshot has arrived;
        // Then Tax return is still shown (rows leave only through the stream).
        let rig = await makeRig()
        await load(rig, nextSnapshot(exampleSuggestions))

        await rig.viewModel.add(P.taxReturn.id)

        XCTAssertEqual(rows(rig.viewModel)?.map(\.id), [P.taxReturn.id, P.renewPassport.id])
    }

    func test_PL_addBeforeTheFirstSnapshot_callsNothing() async {
        // Given no snapshot yet (no target); When Add and Skip are chosen; Then the interactor is not called.
        let rig = await makeRig()

        await rig.viewModel.add(P.taxReturn.id)
        await rig.viewModel.skip(P.taxReturn.id)

        XCTAssertEqual(rig.interactor.calls, [])
    }

    func test_PL_inFlightGuard_secondAddOrSkipOnTheSameRow_ignoredWhileSaving_otherRowAllowed() async {
        // Given rows loaded and the interactor holding calls open;
        // When Add is chosen on Tax return, then Add and Skip again on Tax return while it saves, then Skip on
        // Renew passport;
        // Then Tax return is in flight, only one call is made for it, the other row's skip is made, and once
        // released nothing is in flight.
        let rig = await makeRig()
        await load(rig, nextSnapshot(exampleSuggestions))
        rig.interactor.holdCalls = true

        let first = _Concurrency.Task { await rig.viewModel.add(P.taxReturn.id) }
        _ = await waitUntil { rig.interactor.heldCallCount == 1 }
        XCTAssertEqual(rig.viewModel.inFlight, [P.taxReturn.id])

        await rig.viewModel.add(P.taxReturn.id)
        await rig.viewModel.skip(P.taxReturn.id)
        XCTAssertEqual(rig.interactor.calls, [.accept(P.taxReturn.id, P.nextTargetSprint2)])

        let other = _Concurrency.Task { await rig.viewModel.skip(P.renewPassport.id) }
        _ = await waitUntil { rig.interactor.heldCallCount == 2 }
        XCTAssertEqual(rig.interactor.calls, [.accept(P.taxReturn.id, P.nextTargetSprint2), .skip(P.renewPassport.id, P.nextTargetSprint2)])

        rig.interactor.send(.snapshot(nextSnapshot(exampleSuggestions, total: EffortTotal(hours: 2, includesOpenEnded: false))))
        _ = await waitUntil { self.display(rig.viewModel)?.summary?.totalText.contains("2h") == true }
        XCTAssertEqual(rows(rig.viewModel)?.map(\.isBusy), [true, true])

        rig.interactor.releaseHeldCalls()
        await first.value
        await other.value
        XCTAssertEqual(rig.viewModel.inFlight, [])
    }

    // MARK: Save errors (AC-21)

    func test_PL_AC21_addFailsToSave_alert_rowStays_retryRepeatsTheCall() async {
        // Given rows loaded and the accept fails with `PersistenceError.saveFailed`;
        // When Add is chosen on Tax return, then "Try Again" after the store recovers;
        // Then an alert shows and the row stays and is not busy; the retry calls accept again for the same
        // task and target, and the alert goes away.
        let rig = await makeRig()
        await load(rig, nextSnapshot(exampleSuggestions))
        rig.interactor.acceptError = PersistenceError.saveFailed

        await rig.viewModel.add(P.taxReturn.id)

        XCTAssertNotNil(rig.viewModel.alert)
        XCTAssertEqual(rows(rig.viewModel)?.map(\.id), [P.taxReturn.id, P.renewPassport.id])
        XCTAssertEqual(rig.viewModel.inFlight, [])

        rig.interactor.acceptError = nil
        await rig.viewModel.retryAfterAlert()

        XCTAssertEqual(rig.interactor.calls, [.accept(P.taxReturn.id, P.nextTargetSprint2), .accept(P.taxReturn.id, P.nextTargetSprint2)])
        XCTAssertNil(rig.viewModel.alert)
    }

    func test_PL_AC21_skipFailsToSave_alert_dismissKeepsTheRow_noRetryCall() async {
        // Given rows loaded and the skip fails to save;
        // When Skip is chosen on Renew passport and the alert is dismissed with OK;
        // Then the alert showed, after OK it is gone, the row stays, and no further call was made.
        let rig = await makeRig()
        await load(rig, nextSnapshot(exampleSuggestions))
        rig.interactor.skipError = PersistenceError.saveFailed

        await rig.viewModel.skip(P.renewPassport.id)
        XCTAssertNotNil(rig.viewModel.alert)

        rig.viewModel.dismissAlert()

        XCTAssertNil(rig.viewModel.alert)
        XCTAssertEqual(rows(rig.viewModel)?.map(\.id), [P.taxReturn.id, P.renewPassport.id])
        XCTAssertEqual(rig.interactor.calls, [.skip(P.renewPassport.id, P.nextTargetSprint2)])
    }

    func test_PL_AC21_retryAfterSkipFailure_repeatsTheSkip() async {
        // Given a failed skip of Renew passport; When "Try Again" is chosen after the store recovers;
        // Then the skip is called again for the same task and target.
        let rig = await makeRig()
        await load(rig, nextSnapshot(exampleSuggestions))
        rig.interactor.skipError = PersistenceError.saveFailed
        await rig.viewModel.skip(P.renewPassport.id)

        rig.interactor.skipError = nil
        await rig.viewModel.retryAfterAlert()

        XCTAssertEqual(rig.interactor.calls, [.skip(P.renewPassport.id, P.nextTargetSprint2), .skip(P.renewPassport.id, P.nextTargetSprint2)])
        XCTAssertNil(rig.viewModel.alert)
    }

    func test_PL_guardErrors_areSilent() async {
        // Given rows loaded;
        // When accept throws `noLongerSuggested`, `planningEnded` or `taskNotFound`, and skip throws `noLongerSuggested`;
        // Then no alert is ever shown (the stream shows the truth).
        let rig = await makeRig()
        await load(rig, nextSnapshot(exampleSuggestions))
        let errors: [any Error] = [PlanningError.noLongerSuggested, PlanningError.planningEnded, TaskActionError.taskNotFound]

        for error in errors {
            rig.interactor.acceptError = error
            await rig.viewModel.add(P.taxReturn.id)
            XCTAssertNil(rig.viewModel.alert, "\(error)")
        }
        rig.interactor.skipError = PlanningError.noLongerSuggested
        await rig.viewModel.skip(P.renewPassport.id)
        XCTAssertNil(rig.viewModel.alert)
    }

    // MARK: Ending and closing (AC-8, AC-12, AC-43, AC-47)

    func test_PL_AC43_ended_closesTheFlowOnce() async {
        // Given rows loaded;
        // When the stream sends `.ended` (the mode for the day changed) and finishes;
        // Then the state is ended and the flow is closed exactly once, with no alert.
        let rig = await makeRig()
        await load(rig, nextSnapshot(exampleSuggestions))

        rig.interactor.send(.ended)
        rig.interactor.finish()
        _ = await waitUntil { rig.viewModel.state == .ended }
        await rig.run.value

        XCTAssertEqual(rig.viewModel.state, .ended)
        XCTAssertEqual(rig.closes.count, 1)
        XCTAssertNil(rig.viewModel.alert)
    }

    func test_PL_AC38_endedAsTheFirstValue_closesWithoutLoading() async {
        // Given "Plan this sprint" opened just after day 2 ended;
        // When the first value is `.ended`;
        // Then the state is ended and the flow closes once; nothing was called.
        let rig = await makeRig(mode: .planThisSprint)

        rig.interactor.send(.ended)
        rig.interactor.finish()
        await rig.run.value

        XCTAssertEqual(rig.viewModel.state, .ended)
        XCTAssertEqual(rig.closes.count, 1)
        XCTAssertEqual(rig.interactor.calls, [])
    }

    func test_PL_AC8_AC12_AC47_done_closesTheFlow_decidesNothing() async {
        // Given rows loaded with untouched suggestions (or "all handled");
        // When "Done" is chosen;
        // Then the flow closes once, no accept or skip is called and no alert shows.
        let rig = await makeRig()
        await load(rig, nextSnapshot(exampleSuggestions))

        rig.viewModel.done()

        XCTAssertEqual(rig.closes.count, 1)
        XCTAssertEqual(rig.interactor.calls, [])
        XCTAssertNil(rig.viewModel.alert)
    }
}
