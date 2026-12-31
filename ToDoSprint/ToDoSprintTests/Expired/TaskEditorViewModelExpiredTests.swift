import Foundation
import XCTest
@testable import ToDoSprint

/// TaskEditorViewModel expired mode (S-12; BT TSD 8.4; EX TSD 8.3, 8.4) and the switch in place when the
/// edited task expires (EX AC-48, AC-49; BT AC-48), with FakeTaskEditorInteractorForExpired.
/// Dates pinned to en_GB.
@MainActor
final class TaskEditorViewModelExpiredTests: XCTestCase {

    private typealias X = ExpiredFixtures
    private typealias F = TasksFixtures

    private let changesStillHere = SaveErrorAlert(title: "Couldn't save", message: "Your changes are still here. Try again.")

    private func snapshot(
        _ task: ToDoSprint.Task,
        bucketName: String = "Work",
        today: CalendarDay,
        overdue: OverdueAge?
    ) -> TaskEditorSnapshot {
        TaskEditorSnapshot(
            today: today,
            placedTask: PlacedTask(task: task, placement: .none, bucketName: bucketName),
            isExpired: overdue != nil,
            overdue: overdue,
            buckets: X.allBuckets
        )
    }

    /// Call dentist (Firm Thu 10 Jan, Work, 1h) open in an edit sheet on Thu 10 Jan.
    private func makeEditingDentist() async -> (TaskEditorViewModel, FakeTaskEditorInteractorForExpired, _Concurrency.Task<Void, Never>) {
        let fake = FakeTaskEditorInteractorForExpired(snapshot: .some(snapshot(X.callDentist, today: X.tomorrow, overdue: nil)))
        let viewModel = TaskEditorViewModel(interactor: fake, mode: .edit(X.callDentist.id), locale: Fixtures.gbLocale)
        let loading = _Concurrency.Task { await viewModel.load() }
        let loaded = await waitUntil { viewModel.title == X.callDentist.title && viewModel.calendarLowerBound != nil }
        XCTAssertTrue(loaded, "the edit snapshot never loaded")
        return (viewModel, fake, loading)
    }

    /// Call dentist as written into Expired at midnight: expiredOn Thu 10 Jan, today Fri 11 Jan.
    private var dentistExpiredSnapshot: TaskEditorSnapshot {
        var expired = X.callDentist
        expired.expiredOn = X.tomorrow
        return snapshot(expired, today: Fixtures.day(2030, 1, 11), overdue: .days(1))
    }

    /// Submit expenses opened from S-10 in expired mode.
    private func makeExpired() async -> (TaskEditorViewModel, FakeTaskEditorInteractorForExpired, _Concurrency.Task<Void, Never>) {
        let fake = FakeTaskEditorInteractorForExpired(snapshot: .some(snapshot(X.submitExpenses, today: X.today, overdue: .days(2))))
        let viewModel = TaskEditorViewModel(interactor: fake, mode: .expired(X.submitExpenses.id), locale: Fixtures.gbLocale)
        let loading = _Concurrency.Task { await viewModel.load() }
        let loaded = await waitUntil { viewModel.title == X.submitExpenses.title }
        XCTAssertTrue(loaded, "the expired snapshot never loaded")
        return (viewModel, fake, loading)
    }

    // MARK: The switch in place (AC-48, AC-49; BT AC-48)

    func test_EX_AC48_BT_AC48_taskExpiresWhileEditing_switchesInPlace_keepsTypedTitleAndEffort() async {
        // Given Call dentist's edit sheet with a typed title, effort 3, and unsaved deadline (Soft Fri 18 Jan)
        // and bucket (Home) edits with the deadline section open;
        // When its snapshot arrives with isExpired (midnight);
        // Then the mode is .expired in place, the typed title and effort are kept, deadline and bucket are back
        // to the saved values, the section collapsed, deadline and bucket are read-only, details are shown,
        // and the sheet does not close.
        let (viewModel, fake, loading) = await makeEditingDentist()
        defer { loading.cancel() }
        viewModel.title = "Call dentist about the filling"
        viewModel.selectEffort(F.effort(3))
        viewModel.selectDeadlineKind(.soft)
        viewModel.selectDeadlineDay(X.fri18Jan)
        viewModel.selectBucket(F.home.id)
        viewModel.isDeadlineSectionExpanded = true

        guard case .edit = viewModel.mode else { return XCTFail("not in edit mode before the switch") }

        fake.sendSnapshot(dentistExpiredSnapshot)

        _ = await waitUntil { viewModel.mode == .expired(X.callDentist.id) }
        XCTAssertEqual(viewModel.mode, .expired(X.callDentist.id))
        XCTAssertEqual(viewModel.title, "Call dentist about the filling")
        XCTAssertEqual(viewModel.effort, F.effort(3))
        XCTAssertEqual(viewModel.deadlineKind, .firm)
        XCTAssertEqual(viewModel.deadlineDay, X.tomorrow)
        XCTAssertEqual(viewModel.bucketID, F.work.id)
        XCTAssertFalse(viewModel.isDeadlineSectionExpanded)
        XCTAssertFalse(viewModel.isDeadlineEditable)
        XCTAssertFalse(viewModel.isBucketEditable)
        XCTAssertNotNil(viewModel.expiredDetails)
        XCTAssertFalse(viewModel.didClose)
        XCTAssertNil(viewModel.discardPrompt)
    }

    func test_EX_AC49_afterTheSwitch_actionsAreExtendMarkDoneDelete_noAddToSprint() async {
        // Given the edited task expired while open;
        // Then the actions are Extend, Mark done, Delete (the only deadline change is Extend; no Add to sprint),
        // and Delete is not destructive.
        let (viewModel, fake, loading) = await makeEditingDentist()
        defer { loading.cancel() }

        fake.sendSnapshot(dentistExpiredSnapshot)
        _ = await waitUntil { viewModel.mode == .expired(X.callDentist.id) }

        XCTAssertEqual(viewModel.actions.map(\.action), [.extend, .markDone, .delete])
        XCTAssertEqual(viewModel.actions.first { $0.action == .delete }?.isDestructive, false)
    }

    func test_EX_AC48_afterTheSwitch_unsavedChanges_compareTitleAndEffortOnly() async {
        // Given only the deadline was edited (Soft) before the task expired;
        // Then after the switch there are no unsaved changes (the dropped deadline edit does not count),
        // and typing a title afterwards makes it unsaved.
        let (viewModel, fake, loading) = await makeEditingDentist()
        defer { loading.cancel() }
        viewModel.selectDeadlineKind(.soft)

        fake.sendSnapshot(dentistExpiredSnapshot)
        _ = await waitUntil { viewModel.mode == .expired(X.callDentist.id) }

        XCTAssertFalse(viewModel.hasUnsavedChanges)
        viewModel.title = "Call the dentist"
        XCTAssertTrue(viewModel.hasUnsavedChanges)
    }

    func test_EX_editMode_notExpiredSnapshot_staysInEditMode() async {
        // Given the edit sheet is open; When a new snapshot arrives that is not expired;
        // Then the mode stays .edit and the typed title is kept.
        let (viewModel, fake, loading) = await makeEditingDentist()
        defer { loading.cancel() }
        viewModel.title = "Typed"

        fake.sendSnapshot(snapshot(X.callDentist, today: X.tomorrow, overdue: nil))
        try? await _Concurrency.Task.sleep(for: .milliseconds(50))

        XCTAssertEqual(viewModel.mode, .edit(X.callDentist.id))
        XCTAssertEqual(viewModel.title, "Typed")
    }

    // MARK: Expired mode from S-10 (AC-39, AC-40)

    func test_EX_AC40_expiredMode_deadlineAndBucketReadOnly_detailsShown() async {
        // Given S-12 opened for Submit expenses; Then deadline and bucket are not editable and details are shown.
        let (viewModel, _, loading) = await makeExpired()
        defer { loading.cancel() }

        XCTAssertFalse(viewModel.isDeadlineEditable)
        XCTAssertFalse(viewModel.isBucketEditable)
        XCTAssertNotNil(viewModel.expiredDetails)
        XCTAssertEqual(viewModel.actions.map(\.action), [.extend, .markDone, .delete])
    }

    func test_EX_AC39_expiredMode_save_sendsTheTypedTitleAndEffort_andCloses() async {
        // Given S-12 for Submit expenses; When the title "  Submit May expenses " and effort 4 are saved;
        // Then updateTask is called once with that title (trimmed by the save) and effort 4, and the sheet closes.
        let (viewModel, fake, loading) = await makeExpired()
        defer { loading.cancel() }
        viewModel.title = "  Submit May expenses "
        viewModel.selectEffort(F.effort(4))

        await viewModel.save()

        XCTAssertEqual(fake.updateCalls.count, 1)
        XCTAssertEqual(fake.updateCalls.first?.taskID, X.submitExpenses.id)
        XCTAssertEqual(fake.updateCalls.first?.draft.title.trimmingCharacters(in: .whitespacesAndNewlines), "Submit May expenses")
        XCTAssertEqual(fake.updateCalls.first?.draft.effort, F.effort(4))
        XCTAssertTrue(viewModel.didClose)
    }

    func test_EX_AC39_expiredMode_saveRejected_emptyTitle_messageShown_textKept() async {
        // Given the save is rejected as an empty title; When "   " is saved;
        // Then "Add a title to save." shows, the typed text stays and the sheet stays open.
        let (viewModel, fake, loading) = await makeExpired()
        defer { loading.cancel() }
        fake.updateErrors = [TaskValidationError(issues: [.titleEmpty])]
        viewModel.title = "   "

        await viewModel.save()

        XCTAssertEqual(viewModel.titleMessage, "Add a title to save.")
        XCTAssertEqual(viewModel.title, "   ")
        XCTAssertFalse(viewModel.didClose)
    }

    func test_EX_AC20_expiredMode_saveFails_alert_textAndEffortKept() async {
        // Given the write fails; When an edited title is saved;
        // Then O-5 "Your changes are still here. Try again." shows and the title and effort stay.
        let (viewModel, fake, loading) = await makeExpired()
        defer { loading.cancel() }
        fake.updateErrors = [PersistenceError.saveFailed]
        viewModel.title = "Submit May expenses"
        viewModel.selectEffort(F.effort(5))

        await viewModel.save()

        XCTAssertEqual(viewModel.alert, changesStillHere)
        XCTAssertEqual(viewModel.title, "Submit May expenses")
        XCTAssertEqual(viewModel.effort, F.effort(5))
        XCTAssertFalse(viewModel.didClose)
    }

    func test_EX_expiredMode_snapshotNoLongerExpired_closesWithoutTheDiscardPrompt() async {
        // Given S-12 with an unsaved title; When the snapshot arrives not expired (extended);
        // Then the sheet closes without O-7.
        let (viewModel, fake, loading) = await makeExpired()
        defer { loading.cancel() }
        viewModel.title = "Typed"
        var extended = X.submitExpenses
        extended.deadline = .firm(X.wed16Jan)
        extended.expiredOn = nil

        fake.sendSnapshot(snapshot(extended, today: X.today, overdue: nil))

        _ = await waitUntil { viewModel.didClose }
        XCTAssertTrue(viewModel.didClose)
        XCTAssertNil(viewModel.discardPrompt)
    }

    func test_EX_expiredMode_taskGone_closes() async {
        // Given S-12 is open; When a nil snapshot arrives (deleted elsewhere); Then the sheet closes.
        let (viewModel, fake, loading) = await makeExpired()
        defer { loading.cancel() }

        fake.sendSnapshot(nil)

        _ = await waitUntil { viewModel.didClose }
        XCTAssertTrue(viewModel.didClose)
    }

    func test_EX_AC28_AC11_expiredMode_markDoneAndDelete_callTheInteractor_andClose() async {
        // Given S-12 for Submit expenses with no edits; When Mark done is run; Then markDone is called and the
        // sheet closes; likewise Delete on a second sheet.
        let (viewModel, fake, loading) = await makeExpired()
        defer { loading.cancel() }

        await viewModel.run(.markDone)

        XCTAssertEqual(fake.commandCalls, [.markDone(X.submitExpenses.id)])
        XCTAssertEqual(fake.updateCalls, [])
        XCTAssertTrue(viewModel.didClose)

        let (second, secondFake, secondLoading) = await makeExpired()
        defer { secondLoading.cancel() }
        await second.run(.delete)
        XCTAssertEqual(secondFake.commandCalls, [.deleteTask(X.submitExpenses.id)])
        XCTAssertTrue(second.didClose)
    }

    func test_EX_expiredMode_markDone_withUnsavedTitle_savesFirst_thenMarksDone() async {
        // Given S-12 with an edited title; When Mark done is run;
        // Then updateTask runs first with the title, then markDone.
        let (viewModel, fake, loading) = await makeExpired()
        defer { loading.cancel() }
        viewModel.title = "Submit May expenses"

        await viewModel.run(.markDone)

        XCTAssertEqual(fake.updateCalls.map(\.draft.title), ["Submit May expenses"])
        XCTAssertEqual(fake.commandCalls, [.markDone(X.submitExpenses.id)])
    }

    // MARK: Extend from S-12 (AC-49; EX TSD 8.4 beforeApply)

    func test_EX_AC49_saveBeforeExtend_withUnsavedEdits_savesTitleAndEffort() async throws {
        // Given S-12 with an edited title and effort; When the pushed S-11 runs saveBeforeExtend;
        // Then updateTask is called once with them.
        let (viewModel, fake, loading) = await makeExpired()
        defer { loading.cancel() }
        viewModel.title = "Submit May expenses"
        viewModel.selectEffort(F.effort(3))

        try await viewModel.saveBeforeExtend()

        XCTAssertEqual(fake.updateCalls.map(\.draft.title), ["Submit May expenses"])
        XCTAssertEqual(fake.updateCalls.map(\.draft.effort), [F.effort(3)])
    }

    func test_EX_AC49_saveBeforeExtend_withoutEdits_writesNothing() async throws {
        // Given S-12 with no edits; When saveBeforeExtend runs; Then nothing is written.
        let (viewModel, fake, loading) = await makeExpired()
        defer { loading.cancel() }

        try await viewModel.saveBeforeExtend()

        XCTAssertEqual(fake.updateCalls, [])
    }

    func test_EX_AC49_saveBeforeExtend_saveFails_rethrows_andShowsTheAlert() async {
        // Given the save before the extension fails; When saveBeforeExtend runs;
        // Then it throws (so nothing is extended) and S-12 shows "Your changes are still here. Try again.".
        let (viewModel, fake, loading) = await makeExpired()
        defer { loading.cancel() }
        fake.updateErrors = [PersistenceError.saveFailed]
        viewModel.title = "Submit May expenses"

        do {
            try await viewModel.saveBeforeExtend()
            XCTFail("saveBeforeExtend did not throw")
        } catch {}

        XCTAssertEqual(viewModel.alert, changesStillHere)
        XCTAssertEqual(viewModel.title, "Submit May expenses")
    }

    func test_EX_AC49_saveBeforeExtend_invalidTitle_rethrows_andShowsTheMessage() async {
        // Given the save before the extension is rejected as an empty title;
        // Then saveBeforeExtend throws and "Add a title to save." shows.
        let (viewModel, fake, loading) = await makeExpired()
        defer { loading.cancel() }
        fake.updateErrors = [TaskValidationError(issues: [.titleEmpty])]
        viewModel.title = " "

        do {
            try await viewModel.saveBeforeExtend()
            XCTFail("saveBeforeExtend did not throw")
        } catch {}

        XCTAssertEqual(viewModel.titleMessage, "Add a title to save.")
    }

    func test_EX_AC49_openExtend_pushesS11_extendFinished_closesWithoutPrompt() async {
        // Given S-12; When "Extend…" is chosen; Then S-11 is pushed and nothing is written;
        // When the extension finishes; Then the sheet closes without O-7, even with typed text.
        let (viewModel, fake, loading) = await makeExpired()
        defer { loading.cancel() }
        viewModel.title = "Typed"

        viewModel.openExtend()
        XCTAssertTrue(viewModel.isExtendPresented)
        XCTAssertEqual(fake.updateCalls, [])

        viewModel.extendFinished()
        XCTAssertTrue(viewModel.didClose)
        XCTAssertNil(viewModel.discardPrompt)
    }
}
