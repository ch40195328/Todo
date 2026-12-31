import Foundation
import XCTest
@testable import ToDoSprint

/// ExpiredListViewModel (S-10; EX TSD 8.2) with FakeExpiredListInteractor, and the row label rules of
/// ExpiredTaskRowDisplayMapper that carry behaviour (EX TSD 8.1: the day count, or the date after a clock
/// set back). Today is Wed 9 Jan 2030; dates pinned to en_GB.
@MainActor
final class ExpiredListViewModelTests: XCTestCase {

    private typealias X = ExpiredFixtures

    private let nothingChanged = SaveErrorAlert(title: "Couldn't save", message: "Nothing was changed. Try again.")

    private func item(_ task: ToDoSprint.Task, _ bucketName: String, _ overdue: OverdueAge) -> ExpiredTaskItem {
        ExpiredTaskItem(task: task, bucketName: bucketName, overdue: overdue)
    }

    private var threeItems: ExpiredListSnapshot {
        ExpiredListSnapshot(today: X.today, items: [
            item(X.renewInsurance, "Work", .days(5)),
            item(X.submitExpenses, "Work", .days(2)),
            item(X.payInvoice, "Home", .days(2)),
        ])
    }

    private func rowIDs(_ viewModel: ExpiredListViewModel) -> [TaskID]? {
        guard case .rows(let rows) = viewModel.state else { return nil }
        return rows.map(\.id)
    }

    private func makeLoaded(
        _ snapshot: ExpiredListSnapshot? = nil
    ) async -> (ExpiredListViewModel, FakeExpiredListInteractor, _Concurrency.Task<Void, Never>) {
        let fake = FakeExpiredListInteractor(snapshot: snapshot ?? threeItems)
        let viewModel = ExpiredListViewModel(interactor: fake, locale: Fixtures.gbLocale)
        let loading = _Concurrency.Task { await viewModel.load() }
        let loaded = await waitUntil { viewModel.state != .loading }
        XCTAssertTrue(loaded, "the Expired list never loaded")
        return (viewModel, fake, loading)
    }

    // MARK: Rows (AC-1, AC-29)

    func test_EX_AC29_load_rowsInTheSnapshotsOrder_oneRowPerExpiredTask() async {
        // Given a snapshot of three expired tasks, most overdue first;
        // When the list loads; Then it shows three rows in that order, with the saved titles.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        XCTAssertEqual(fake.subscriptionCount, 1)
        XCTAssertEqual(rowIDs(viewModel), [X.renewInsurance.id, X.submitExpenses.id, X.payInvoice.id])
        if case .rows(let rows) = viewModel.state {
            XCTAssertEqual(rows.map(\.title), ["Renew insurance", "Submit expenses", "Pay invoice"])
        }
    }

    func test_EX_AC44_newSnapshot_replacesTheRows() async {
        // Given the list shows three rows; When a new snapshot arrives with a fourth task (midnight);
        // Then four rows show in the new order.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }
        let dentist = X.expired(4, title: "Call dentist", deadline: .firm(X.tomorrow))

        fake.send(ExpiredListSnapshot(today: Fixtures.day(2030, 1, 11), items: threeItems.items + [item(dentist, "Work", .days(1))]))

        _ = await waitUntil { self.rowIDs(viewModel)?.count == 4 }
        XCTAssertEqual(rowIDs(viewModel), [X.renewInsurance.id, X.submitExpenses.id, X.payInvoice.id, dentist.id])
    }

    // MARK: Emptied (AC-34, AC-47)

    func test_EX_AC34_lastTaskHandled_stateEmptied() async {
        // Given the list shows rows; When an empty snapshot arrives; Then the state is .emptied (S-10 pops).
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        fake.send(ExpiredListSnapshot(today: X.today, items: []))

        _ = await waitUntil { viewModel.state == .emptied }
        XCTAssertEqual(viewModel.state, .emptied)
    }

    func test_EX_AC34_firstSnapshotEmpty_stateEmptied() async {
        // Given Expired is already empty when S-10 loads; Then the state is .emptied.
        let (viewModel, _, loading) = await makeLoaded(ExpiredListSnapshot(today: X.today, items: []))
        defer { loading.cancel() }

        XCTAssertEqual(viewModel.state, .emptied)
    }

    func test_EX_AC47_emptied_callsNothing() async {
        // Given the list empties; Then no task command was called (the pop is not a data change).
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        fake.send(ExpiredListSnapshot(today: X.today, items: []))
        _ = await waitUntil { viewModel.state == .emptied }

        XCTAssertEqual(fake.calls, [])
        XCTAssertEqual(fake.subscriptionCount, 1)
    }

    func test_EX_AC34_undoAfterEmptied_rowsReturn() async {
        // Given the list emptied; When a snapshot with the task arrives again (undo);
        // Then the rows show again.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }
        fake.send(ExpiredListSnapshot(today: X.today, items: []))
        _ = await waitUntil { viewModel.state == .emptied }

        fake.send(ExpiredListSnapshot(today: X.today, items: [item(X.submitExpenses, "Work", .days(2))]))

        _ = await waitUntil { self.rowIDs(viewModel) != nil }
        XCTAssertEqual(rowIDs(viewModel), [X.submitExpenses.id])
    }

    // MARK: Actions (AC-11, AC-28, AC-25, AC-30, AC-40)

    func test_EX_AC28_markDone_callsTheInteractorOnceForThatTask() async {
        // When Submit expenses' Done button is tapped; Then markDone is called once for it, no alert.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        await viewModel.markDone(X.submitExpenses.id)

        XCTAssertEqual(fake.calls, [.markDone(X.submitExpenses.id)])
        XCTAssertNil(viewModel.alert)
        XCTAssertEqual(viewModel.inFlight, [])
    }

    func test_EX_AC11_delete_noPrompt_callsDeleteAtOnce() async {
        // When Submit expenses is deleted; Then deleteTask is called at once (no confirmation state), no alert.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        await viewModel.delete(X.submitExpenses.id)

        XCTAssertEqual(fake.calls, [.deleteTask(X.submitExpenses.id)])
        XCTAssertNil(viewModel.alert)
        XCTAssertNil(viewModel.presented)
    }

    func test_EX_AC25_extend_presentsTheExtendSheet_callsNothing() async {
        // When "Extend" is chosen for Submit expenses; Then S-11 is presented for it and nothing is written.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        viewModel.extend(X.submitExpenses.id)

        XCTAssertEqual(viewModel.presented, .extend(X.submitExpenses.id))
        XCTAssertEqual(fake.calls, [])
    }

    func test_EX_AC6_openDetails_presentsTheExpiredTaskDetails_callsNothing() async {
        // When the Pay invoice row is tapped; Then S-12 is presented for it and nothing is written.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        viewModel.openDetails(X.payInvoice.id)

        XCTAssertEqual(viewModel.presented, .details(X.payInvoice.id))
        XCTAssertEqual(fake.calls, [])
    }

    // MARK: In flight (EX TSD 8.2)

    func test_EX_inFlight_secondTapOnTheSameRow_isIgnoredUntilTheCallReturns() async {
        // Given Submit expenses' markDone call is still in flight;
        // When its Done or Delete is tapped again; Then no second call is made;
        // and another row can still act. After the call returns, the row is no longer in flight.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }
        fake.holdsCalls = true

        let first = _Concurrency.Task { await viewModel.markDone(X.submitExpenses.id) }
        _ = await waitUntil { fake.heldCallCount == 1 }
        XCTAssertEqual(viewModel.inFlight, [X.submitExpenses.id])

        let again = _Concurrency.Task { await viewModel.markDone(X.submitExpenses.id) }
        let delete = _Concurrency.Task { await viewModel.delete(X.submitExpenses.id) }
        let other = _Concurrency.Task { await viewModel.delete(X.payInvoice.id) }
        _ = await waitUntil { fake.heldCallCount == 2 }
        let extra = await waitUntil(timeout: .milliseconds(200)) { fake.calls.count > 2 }

        XCTAssertFalse(extra, "a second call was made for a row in flight")
        XCTAssertEqual(fake.calls, [.markDone(X.submitExpenses.id), .deleteTask(X.payInvoice.id)])

        fake.holdsCalls = false
        fake.releaseHeldCalls()
        _ = await first.value
        _ = await again.value
        _ = await delete.value
        _ = await other.value
        XCTAssertEqual(viewModel.inFlight, [])
        XCTAssertEqual(fake.calls.count, 2)
    }

    // MARK: Errors (AC-20)

    func test_EX_AC20_deleteFails_alertShown_rowsKept_retryRepeatsTheSameCall() async {
        // Given the delete fails with saveFailed;
        // When Submit expenses is deleted; Then O-5 "Couldn't save" / "Nothing was changed. Try again." shows,
        // the rows are unchanged and the row is not in flight;
        // When "Try Again" is tapped; Then deleteTask is called again for the same task and the alert clears.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }
        fake.errors = [PersistenceError.saveFailed]

        await viewModel.delete(X.submitExpenses.id)

        XCTAssertEqual(viewModel.alert, nothingChanged)
        XCTAssertEqual(rowIDs(viewModel), [X.renewInsurance.id, X.submitExpenses.id, X.payInvoice.id])
        XCTAssertEqual(viewModel.inFlight, [])

        await viewModel.retryAfterAlert()

        XCTAssertEqual(fake.calls, [.deleteTask(X.submitExpenses.id), .deleteTask(X.submitExpenses.id)])
        XCTAssertNil(viewModel.alert)
    }

    func test_EX_AC20_markDoneFails_alertShown_okDismissesWithoutCalling() async {
        // Given markDone fails with saveFailed; When Done is tapped, then "OK";
        // Then the alert shows, then clears, and no further call is made.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }
        fake.errors = [PersistenceError.saveFailed]

        await viewModel.markDone(X.payInvoice.id)
        XCTAssertEqual(viewModel.alert, nothingChanged)

        viewModel.dismissAlert()

        XCTAssertNil(viewModel.alert)
        XCTAssertEqual(fake.calls, [.markDone(X.payInvoice.id)])
    }

    func test_EX_taskNotFound_isSilent() async {
        // Given the task was deleted elsewhere (taskNotFound); When Done is tapped; Then no alert.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }
        fake.errors = [TaskActionError.taskNotFound]

        await viewModel.markDone(X.submitExpenses.id)

        XCTAssertNil(viewModel.alert)
        XCTAssertEqual(viewModel.inFlight, [])
    }

    // MARK: Row labels that carry behaviour (AC-5, AC-36, AC-51)

    func test_EX_AC5_AC36_AC51_overdueText_countsWholeDays_orShowsTheDateAfterAClockSetBack() {
        // Given a deadline of Mon 7 Jan;
        // Then 1 day reads "Due yesterday", 3 days "Due 3 days ago", 45 days "Due 45 days ago", and
        // .notCounted (clock set back) reads the date "Due Mon 7 Jan", never "Due today" or a negative count.
        let rows: [(OverdueAge, String, UInt)] = [
            (.days(1), "Due yesterday", #line),
            (.days(3), "Due 3 days ago", #line),
            (.days(45), "Due 45 days ago", #line),
            (.notCounted, "Due Mon 7 Jan", #line),
        ]
        for (overdue, expected, line) in rows {
            XCTAssertEqual(ExpiredTaskRowDisplayMapper.overdueText(overdue, deadlineDay: X.mon7Jan, locale: Fixtures.gbLocale),
                           expected, line: line)
        }
    }

    func test_EX_AC6_row_showsTitleAndOverdueLabel_forItsTask() {
        // Given Submit expenses, 2 days overdue in Work; Then its row has its id, saved title and "Due 2 days ago".
        let row = ExpiredTaskRowDisplayMapper.display(for: item(X.submitExpenses, "Work", .days(2)),
                                                      today: X.today, locale: Fixtures.gbLocale)

        XCTAssertEqual(row.id, X.submitExpenses.id)
        XCTAssertEqual(row.title, "Submit expenses")
        XCTAssertEqual(row.overdueText, "Due 2 days ago")
    }
}
