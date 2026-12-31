import Foundation
import XCTest
@testable import ToDoSprint

/// BucketDetailViewModel (S-08, BT TSD 8.2, BT UX 4) with FakeBucketDetailInteractor; dates pinned to en_GB.
@MainActor
final class BucketDetailViewModelTests: XCTestCase {

    private typealias F = TasksFixtures

    private func snapshot(_ bucket: Bucket, _ tasks: [ToDoSprint.Task]) -> BucketDetailSnapshot {
        BucketDetailSnapshot(bucket: bucket, tasks: tasks.map { PlacedTask(task: $0, bucketName: bucket.name) }, today: F.today)
    }

    private func makeLoaded(
        bucketID: BucketID = TasksFixtures.work.id,
        initial: BucketDetailSnapshot??
    ) async -> (BucketDetailViewModel, FakeBucketDetailInteractor, _Concurrency.Task<Void, Never>) {
        let fake = FakeBucketDetailInteractor(initial: initial)
        let viewModel = BucketDetailViewModel(interactor: fake, bucketID: bucketID, locale: Fixtures.gbLocale)
        let loading = _Concurrency.Task { await viewModel.load() }
        if case .some = initial {
            let loaded = await waitUntil { viewModel.state != .loading }
            XCTAssertTrue(loaded, "state never left .loading")
        }
        return (viewModel, fake, loading)
    }

    private func rows(_ state: BucketDetailViewModel.State) -> [TaskRowDisplay]? {
        if case .tasks(let rows) = state { return rows }
        return nil
    }

    // MARK: States

    func test_BT_bucketDetail_beforeFirstSnapshot_isLoading() async {
        // Given no snapshot has arrived yet; Then the state is .loading.
        let (viewModel, fake, loading) = await makeLoaded(initial: .none)
        defer { loading.cancel() }
        _ = await waitUntil(timeout: .milliseconds(200)) { !fake.requestedBucketIDs.isEmpty }
        XCTAssertEqual(viewModel.state, .loading)
    }

    func test_BT_bucketDetail_load_subscribesForItsBucket() async {
        // Given the ViewModel for Work; When it loads; Then it subscribes to Work's updates.
        let (_, fake, loading) = await makeLoaded(initial: .some(snapshot(F.work, [])))
        defer { loading.cancel() }
        XCTAssertEqual(fake.requestedBucketIDs, [F.work.id])
    }

    func test_BT_AC18_bucketDetail_noTasks_showsEmptyStateWithBucketName() async {
        // Given Work has no tasks; When loaded;
        // Then the title is "Work" and the empty state reads "Nothing in Work yet" / "Add a task to keep it here.".
        let (viewModel, _, loading) = await makeLoaded(initial: .some(snapshot(F.work, [])))
        defer { loading.cancel() }

        XCTAssertEqual(viewModel.title, "Work")
        XCTAssertEqual(viewModel.state, .empty(EmptyStateDisplay(title: "Nothing in Work yet",
                                                                 message: "Add a task to keep it here.")))
    }

    func test_BT_AC18_bucketDetail_emptyInbox_namesInbox() async {
        // Given the first-launch Inbox with no tasks; Then "Nothing in Inbox yet".
        let (viewModel, _, loading) = await makeLoaded(bucketID: F.inbox.id, initial: .some(snapshot(F.inbox, [])))
        defer { loading.cancel() }
        XCTAssertEqual(viewModel.title, "Inbox")
        XCTAssertEqual(viewModel.state, .empty(EmptyStateDisplay(title: "Nothing in Inbox yet",
                                                                 message: "Add a task to keep it here.")))
    }

    func test_BT_AC25_AC26_bucketDetail_tasks_rowsInSnapshotOrder_withMetaLines() async {
        // Given Home's snapshot lists "Renew passport" (3h, Soft, Wed 16 Jan) then "Book dentist" (1h, Someday),
        // and Work's lists "Call bank"; When loaded;
        // Then one row per task, in the snapshot's order, with the BT UX 2 meta lines.
        var callBankInHome = F.callBank
        callBankInHome.bucketID = F.home.id
        let (viewModel, _, loading) = await makeLoaded(
            bucketID: F.home.id, initial: .some(snapshot(F.home, [callBankInHome, F.renewPassport, F.bookDentist])))
        defer { loading.cancel() }

        let shown = rows(viewModel.state)
        XCTAssertEqual(viewModel.title, "Home")
        XCTAssertEqual(shown?.map(\.id), [F.callBank.id, F.renewPassport.id, F.bookDentist.id])
        XCTAssertEqual(shown?.map(\.title), ["Call bank", "Renew passport", "Book dentist"])
        XCTAssertEqual(shown?.map(\.metaText), ["2h · Firm · Due Thu 10 Jan", "3h · Soft · Due Wed 16 Jan", "1h · Someday"])
        XCTAssertEqual(shown?.map(\.firmLabel), ["Firm", nil, nil])
        XCTAssertEqual(shown?.map(\.deadlineText), ["Thu 10 Jan", "Wed 16 Jan", nil])
    }

    func test_BT_AC26_bucketDetail_firmRow_accessibilityLabel() async {
        // Given Work lists "Call bank" (2h, Firm, Thu 10 Jan); Then its VoiceOver label is
        // "Call bank. 2 hours, Firm, due Thursday 10 January."
        let (viewModel, _, loading) = await makeLoaded(initial: .some(snapshot(F.work, [F.callBank])))
        defer { loading.cancel() }
        XCTAssertEqual(rows(viewModel.state)?.first?.accessibilityLabel, "Call bank. 2 hours, Firm, due Thursday 10 January.")
    }

    func test_BT_AC26_bucketDetail_rowsMatchTheSharedMapper() async {
        // Given Work lists "Call bank"; Then the row equals the shared mapper's My Buckets row (identical in every list).
        let (viewModel, _, loading) = await makeLoaded(initial: .some(snapshot(F.work, [F.callBank])))
        defer { loading.cancel() }
        let expected = TaskRowDisplayMapper.display(for: PlacedTask(task: F.callBank, bucketName: "Work"), today: F.today,
                                                    context: .myBuckets, locale: Fixtures.gbLocale)
        XCTAssertEqual(rows(viewModel.state), [expected])
    }

    func test_BT_bucketDetail_bucketGone_stateBucketGone() async {
        // Given the bucket no longer exists (nil snapshot); When loaded; Then .bucketGone (the View pops to S-07).
        let (viewModel, _, loading) = await makeLoaded(initial: .some(nil))
        defer { loading.cancel() }
        XCTAssertEqual(viewModel.state, .bucketGone)
    }

    // MARK: Live updates

    func test_BT_AC18_bucketDetail_lastTaskLeaves_turnsIntoEmptyState() async {
        // Given Work shows "Call bank"; When a snapshot with no tasks arrives; Then the empty state shows.
        let (viewModel, fake, loading) = await makeLoaded(initial: .some(snapshot(F.work, [F.callBank])))
        defer { loading.cancel() }

        fake.send(snapshot(F.work, []))
        let emptied = await waitUntil { if case .empty = viewModel.state { return true } else { return false } }

        XCTAssertTrue(emptied)
        XCTAssertEqual(viewModel.state, .empty(EmptyStateDisplay(title: "Nothing in Work yet",
                                                                 message: "Add a task to keep it here.")))
    }

    func test_BT_AC14_bucketDetail_editedTask_rowUpdatesInPlace() async {
        // Given Work shows "Call bank" 2h Firm; When a snapshot arrives with it changed to 3h Soft due Wed 16 Jan;
        // Then the row shows "3h · Soft · Due Wed 16 Jan" and no "Firm" label.
        let (viewModel, fake, loading) = await makeLoaded(initial: .some(snapshot(F.work, [F.callBank])))
        defer { loading.cancel() }

        var edited = F.callBank
        edited.effort = F.effort(3)
        edited.deadline = .soft(F.wed16Jan)
        fake.send(snapshot(F.work, [edited]))
        let updated = await waitUntil { self.rows(viewModel.state)?.first?.metaText == "3h · Soft · Due Wed 16 Jan" }

        XCTAssertTrue(updated)
        XCTAssertNil(rows(viewModel.state)?.first?.firmLabel)
    }

    func test_BT_bucketDetail_renamedWhileOpen_titleUpdates() async {
        // Given Work is open; When a snapshot with the bucket renamed "Office" arrives; Then the title is "Office".
        let (viewModel, fake, loading) = await makeLoaded(initial: .some(snapshot(F.work, [])))
        defer { loading.cancel() }

        let office = Bucket(id: F.work.id, name: "Office", createdAt: F.work.createdAt)
        fake.send(snapshot(office, []))
        let renamed = await waitUntil { viewModel.title == "Office" }

        XCTAssertTrue(renamed)
        XCTAssertEqual(viewModel.state, .empty(EmptyStateDisplay(title: "Nothing in Office yet",
                                                                 message: "Add a task to keep it here.")))
    }

    func test_BT_bucketDetail_deletedWhileOpen_becomesBucketGone() async {
        // Given Work is open with tasks; When a nil snapshot arrives; Then .bucketGone.
        let (viewModel, fake, loading) = await makeLoaded(initial: .some(snapshot(F.work, [F.callBank])))
        defer { loading.cancel() }

        fake.send(nil)
        let gone = await waitUntil { viewModel.state == .bucketGone }
        XCTAssertTrue(gone)
    }

    // MARK: Intents (AC-12)

    func test_BT_AC12_bucketDetail_newTask_opensEditorWithThisBucketAsOrigin() async {
        // Given Work is open; When "+" or the empty-state "New task" is tapped;
        // Then the editor sheet opens in new mode with origin .bucketDetail(Work) (Work preselected).
        let (viewModel, _, loading) = await makeLoaded(initial: .some(snapshot(F.work, [])))
        defer { loading.cancel() }

        viewModel.newTask()

        XCTAssertEqual(viewModel.presented, TaskEditorLaunch(mode: .new(.bucketDetail(F.work.id))))
    }

    func test_BT_AC14_bucketDetail_rowTap_opensEditorInEditMode() async {
        // Given Work shows "Call bank"; When its row is tapped; Then the editor sheet opens in edit mode for it.
        let (viewModel, _, loading) = await makeLoaded(initial: .some(snapshot(F.work, [F.callBank])))
        defer { loading.cancel() }

        viewModel.openTask(F.callBank.id)

        XCTAssertEqual(viewModel.presented, TaskEditorLaunch(mode: .edit(F.callBank.id)))
    }
}
