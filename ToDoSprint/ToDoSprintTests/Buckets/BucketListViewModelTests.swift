import Foundation
import XCTest
@testable import ToDoSprint

/// BucketListViewModel (BT TSD 8.1, S-07, O-4, O-5; iteration 1: no Expired row, no undo) with FakeBucketListInteractor.
@MainActor
final class BucketListViewModelTests: XCTestCase {

    private let inbox = BucketFixtures.bucket(1, "Inbox", minute: 0)
    private let work = BucketFixtures.bucket(2, "Work", minute: 1)
    private let home = BucketFixtures.bucket(3, "Home", minute: 2)

    private var loading: _Concurrency.Task<Void, Never>?

    override func tearDown() async throws {
        loading?.cancel()
        loading = nil
        try await super.tearDown()
    }

    /// Starts `load()` and waits until the state left `.loading`.
    private func loaded(_ fake: FakeBucketListInteractor) async -> BucketListViewModel {
        let viewModel = BucketListViewModel(interactor: fake)
        loading = _Concurrency.Task { await viewModel.load() }
        _ = await track1WaitUntil { viewModel.state != .loading }
        return viewModel
    }

    private func display(of viewModel: BucketListViewModel, file: StaticString = #filePath, line: UInt = #line) -> BucketListDisplay? {
        guard case .loaded(let display) = viewModel.state else {
            XCTFail("state is \(viewModel.state)", file: file, line: line)
            return nil
        }
        return display
    }

    // MARK: States

    func test_BT_S07_initialState_isLoading_nothingPresented() {
        // Given a new view model; Then it is loading, with no prompt, highlight, alert or sheet.
        let viewModel = BucketListViewModel(interactor: FakeBucketListInteractor(snapshot: nil))

        XCTAssertEqual(viewModel.state, .loading)
        XCTAssertNil(viewModel.deletionPrompt)
        XCTAssertNil(viewModel.highlightedBucketID)
        XCTAssertNil(viewModel.alert)
        XCTAssertNil(viewModel.presented)
    }

    func test_BT_AC31_noBuckets_showsNoBucketsState_withCopy() async {
        // Given every bucket was deleted (empty snapshot); When loaded;
        // Then "No buckets" / "Buckets keep your tasks organised. Every task lives in one."
        let viewModel = await loaded(FakeBucketListInteractor(snapshot: BucketFixtures.snapshot([])))

        XCTAssertEqual(viewModel.state, .noBuckets(EmptyStateDisplay(
            title: "No buckets",
            message: "Buckets keep your tasks organised. Every task lives in one."
        )))
    }

    func test_BT_AC17_firstLaunch_inboxRow_noTasks_withInvitation() async {
        // Given only Inbox with no tasks (first launch); When loaded;
        // Then one row "Inbox" / "No tasks" and the invitation "Inbox is ready for your first task."
        let viewModel = await loaded(FakeBucketListInteractor(snapshot: BucketFixtures.snapshot([(inbox, 0)])))

        XCTAssertEqual(display(of: viewModel), BucketListDisplay(
            rows: [BucketRowDisplay(id: inbox.id, name: "Inbox", countText: "No tasks")],
            firstTaskInvitation: "Inbox is ready for your first task."
        ))
    }

    func test_BT_AC17_invitation_goesOnceATaskExists() async {
        // Given only Inbox, now holding 1 task; Then no invitation.
        let viewModel = await loaded(FakeBucketListInteractor(snapshot: BucketFixtures.snapshot([(inbox, 1)])))

        XCTAssertNil(display(of: viewModel)?.firstTaskInvitation)
    }

    func test_BT_AC17_invitation_notShownWithTwoBuckets() async {
        // Given Inbox and Work, both empty; Then no invitation (it is for a single bucket only).
        let viewModel = await loaded(FakeBucketListInteractor(snapshot: BucketFixtures.snapshot([(inbox, 0), (work, 0)])))

        XCTAssertNil(display(of: viewModel)?.firstTaskInvitation)
    }

    func test_BT_AC1_rows_creationOrder_countTexts_noTasks_oneTask_manyTasks() async {
        // Given Inbox (0), Work (1), Home (5) in creation order;
        // Then rows keep that order with "No tasks", "1 task", "5 tasks".
        let viewModel = await loaded(FakeBucketListInteractor(snapshot: BucketFixtures.snapshot([(inbox, 0), (work, 1), (home, 5)])))

        XCTAssertEqual(display(of: viewModel)?.rows, [
            BucketRowDisplay(id: inbox.id, name: "Inbox", countText: "No tasks"),
            BucketRowDisplay(id: work.id, name: "Work", countText: "1 task"),
            BucketRowDisplay(id: home.id, name: "Home", countText: "5 tasks"),
        ])
    }

    func test_BT_AC1_rows_countText_two_and_large() async {
        // Given Work (2) and Home (120); Then "2 tasks" and "120 tasks".
        let viewModel = await loaded(FakeBucketListInteractor(snapshot: BucketFixtures.snapshot([(work, 2), (home, 120)])))

        XCTAssertEqual(display(of: viewModel)?.rows.map(\.countText), ["2 tasks", "120 tasks"])
    }

    func test_BT_AC1_AC3_snapshotUpdates_followedInPlace() async {
        // Given Inbox and Work are shown; When a snapshot arrives with Work renamed "Office" and a new bucket "Home";
        // Then the rows update to Inbox, Office, Home without reloading.
        let fake = FakeBucketListInteractor(snapshot: BucketFixtures.snapshot([(inbox, 0), (work, 1)]))
        let viewModel = await loaded(fake)

        let office = Bucket(id: work.id, name: "Office", createdAt: work.createdAt)
        fake.send(BucketFixtures.snapshot([(inbox, 0), (office, 1), (home, 0)]))
        let updated = await track1WaitUntil { (self.display(of: viewModel)?.rows.count ?? 0) == 3 }

        XCTAssertTrue(updated)
        XCTAssertEqual(display(of: viewModel)?.rows.map(\.name), ["Inbox", "Office", "Home"])
        XCTAssertEqual(fake.calls.filter { $0 == .bucketListUpdates }.count, 1, "one subscription")
    }

    func test_BT_AC4_lastBucketDeleted_switchesToNoBucketsState() async {
        // Given Inbox is shown; When the snapshot becomes empty; Then the No buckets state shows.
        let fake = FakeBucketListInteractor(snapshot: BucketFixtures.snapshot([(inbox, 0)]))
        let viewModel = await loaded(fake)

        fake.send(BucketFixtures.snapshot([]))
        let switched = await track1WaitUntil {
            if case .noBuckets = viewModel.state { return true }
            return false
        }

        XCTAssertTrue(switched, "state is \(viewModel.state)")
    }

    // MARK: Delete prompt (O-4, AC-4, AC-5)

    private func prompt(for summary: BucketDeletionSummary, bucket: Bucket) async -> (BucketListViewModel, FakeBucketListInteractor) {
        let fake = FakeBucketListInteractor(snapshot: BucketFixtures.snapshot([(bucket, summary.openTaskCount)]))
        fake.deletionSummaries[bucket.id] = summary
        let viewModel = await loaded(fake)
        await viewModel.requestDelete(bucket.id)
        return (viewModel, fake)
    }

    func test_BT_AC4_requestDelete_manyTasks_promptTitleMessageAndConfirm() async {
        // Given Work holds 3 open tasks; When delete is chosen;
        // Then O-4: "Delete “Work”?", "This deletes its 3 tasks, including any in your sprint.", "Delete Bucket and 3 Tasks".
        let (viewModel, fake) = await prompt(for: BucketDeletionSummary(bucketName: "Work", openTaskCount: 3), bucket: work)

        XCTAssertEqual(viewModel.deletionPrompt, BucketDeletionPrompt(
            bucketID: work.id,
            title: "Delete “Work”?",
            message: "This deletes its 3 tasks, including any in your sprint.",
            confirmTitle: "Delete Bucket and 3 Tasks"
        ))
        XCTAssertEqual(fake.deleteBucketCalls, [], "asking is not deleting")
    }

    func test_BT_AC4_requestDelete_fiveTasks_confirmTitle() async {
        // Given Work holds 5 open tasks; Then the confirm button is "Delete Bucket and 5 Tasks".
        let (viewModel, _) = await prompt(for: BucketDeletionSummary(bucketName: "Work", openTaskCount: 5), bucket: work)

        XCTAssertEqual(viewModel.deletionPrompt?.message, "This deletes its 5 tasks, including any in your sprint.")
        XCTAssertEqual(viewModel.deletionPrompt?.confirmTitle, "Delete Bucket and 5 Tasks")
    }

    func test_BT_AC4_requestDelete_oneTask_singularCopy() async {
        // Given Work holds 1 open task;
        // Then "This deletes its 1 task, including if it's in your sprint." and "Delete Bucket and 1 Task".
        let (viewModel, _) = await prompt(for: BucketDeletionSummary(bucketName: "Work", openTaskCount: 1), bucket: work)

        XCTAssertEqual(viewModel.deletionPrompt, BucketDeletionPrompt(
            bucketID: work.id,
            title: "Delete “Work”?",
            message: "This deletes its 1 task, including if it's in your sprint.",
            confirmTitle: "Delete Bucket and 1 Task"
        ))
    }

    func test_BT_AC4_requestDelete_noTasks_plainCopy() async {
        // Given Home holds no tasks; Then "Delete “Home”?", "It has no open tasks.", "Delete Bucket".
        let (viewModel, _) = await prompt(for: BucketDeletionSummary(bucketName: "Home", openTaskCount: 0), bucket: home)

        XCTAssertEqual(viewModel.deletionPrompt, BucketDeletionPrompt(
            bucketID: home.id,
            title: "Delete “Home”?",
            message: "It has no open tasks.",
            confirmTitle: "Delete Bucket"
        ))
    }

    func test_BT_AC4_requestDelete_usesTheSummaryName_currentSpelling() async {
        // Given the summary reports the bucket's current name "Office" (renamed since the row was drawn);
        // Then the title uses "Office".
        let (viewModel, _) = await prompt(for: BucketDeletionSummary(bucketName: "Office", openTaskCount: 2), bucket: work)

        XCTAssertEqual(viewModel.deletionPrompt?.title, "Delete “Office”?")
    }

    func test_BT_AC4_confirmDelete_deletesThePromptedBucket_clearsPrompt() async {
        // Given the O-4 prompt for Work; When the user confirms; Then deleteBucket(Work) is called once and the prompt closes.
        let (viewModel, fake) = await prompt(for: BucketDeletionSummary(bucketName: "Work", openTaskCount: 3), bucket: work)

        await viewModel.confirmDelete()

        XCTAssertEqual(fake.deleteBucketCalls, [work.id])
        XCTAssertNil(viewModel.deletionPrompt)
        XCTAssertNil(viewModel.alert)
    }

    func test_BT_AC5_cancelDelete_clearsPrompt_callsNothing() async {
        // Given the O-4 prompt for Work; When the user cancels; Then the prompt closes and nothing is deleted.
        let (viewModel, fake) = await prompt(for: BucketDeletionSummary(bucketName: "Work", openTaskCount: 3), bucket: work)
        let callsBefore = fake.calls

        viewModel.cancelDelete()

        XCTAssertNil(viewModel.deletionPrompt)
        XCTAssertEqual(fake.calls, callsBefore, "cancel calls nothing")
        XCTAssertEqual(fake.deleteBucketCalls, [])
        XCTAssertNotNil(display(of: viewModel), "the list stays as it was")
    }

    func test_BT_AC5_confirmWithoutPrompt_deletesNothing() async {
        // Given no prompt is showing (cancelled before); When confirm arrives; Then nothing is deleted.
        let (viewModel, fake) = await prompt(for: BucketDeletionSummary(bucketName: "Work", openTaskCount: 1), bucket: work)
        viewModel.cancelDelete()

        await viewModel.confirmDelete()

        XCTAssertEqual(fake.deleteBucketCalls, [])
    }

    // MARK: Save error (O-5 action variant)

    func test_BT_AC4_confirmDelete_fails_showsCouldntSave_nothingWasChanged() async {
        // Given deleting fails; When the user confirms;
        // Then O-5: "Couldn't save" / "Nothing was changed. Try again."
        let (viewModel, fake) = await prompt(for: BucketDeletionSummary(bucketName: "Work", openTaskCount: 3), bucket: work)
        fake.deleteBucketError = .saveFailed

        await viewModel.confirmDelete()

        XCTAssertEqual(viewModel.alert, SaveErrorAlert(title: "Couldn't save", message: "Nothing was changed. Try again."))
        XCTAssertEqual(fake.deleteBucketCalls, [work.id])
    }

    func test_BT_AC4_confirmDelete_fails_tryAgain_repeatsTheDelete() async {
        // Given the delete failed and O-5 shows; When "Try Again" is tapped with the store working;
        // Then deleteBucket(Work) is called again and the alert closes.
        let (viewModel, fake) = await prompt(for: BucketDeletionSummary(bucketName: "Work", openTaskCount: 3), bucket: work)
        fake.deleteBucketError = .saveFailed
        await viewModel.confirmDelete()

        fake.deleteBucketError = nil
        await viewModel.retryAfterAlert()

        XCTAssertEqual(fake.deleteBucketCalls, [work.id, work.id])
        XCTAssertNil(viewModel.alert)
    }

    func test_BT_AC4_confirmDelete_fails_ok_closesAlert_noRetry() async {
        // Given O-5 shows after a failed delete; When "OK" is tapped; Then the alert closes and nothing is called again.
        let (viewModel, fake) = await prompt(for: BucketDeletionSummary(bucketName: "Work", openTaskCount: 3), bucket: work)
        fake.deleteBucketError = .saveFailed
        await viewModel.confirmDelete()

        viewModel.dismissAlert()

        XCTAssertNil(viewModel.alert)
        XCTAssertEqual(fake.deleteBucketCalls, [work.id])
    }

    // MARK: Create, highlight (DP-1 A), sheets

    func test_BT_AC1_bucketCreated_staysOnList_highlightsNewRow() async {
        // Given the list is shown; When S-09 reports a created bucket;
        // Then the new row is highlighted (the user stays on S-07); highlightEnded clears it.
        let fake = FakeBucketListInteractor(snapshot: BucketFixtures.snapshot([(inbox, 0), (work, 0)]))
        let viewModel = await loaded(fake)

        viewModel.bucketCreated(work.id)
        XCTAssertEqual(viewModel.highlightedBucketID, work.id)

        viewModel.highlightEnded()
        XCTAssertNil(viewModel.highlightedBucketID)
        XCTAssertNotNil(display(of: viewModel))
    }

    func test_BT_AC1_newBucket_presentsBucketNameSheetInCreateMode() async {
        // Given the list; When "New bucket" is tapped; Then S-09 opens in create mode.
        let viewModel = await loaded(FakeBucketListInteractor(snapshot: BucketFixtures.snapshot([(inbox, 0)])))

        viewModel.newBucket()

        XCTAssertEqual(viewModel.presented, .bucketName(.create))
    }

    func test_BT_AC31_newBucket_fromNoBucketsState_presentsCreate() async {
        // Given the No buckets state; When its "New bucket" button is tapped; Then S-09 opens in create mode.
        let viewModel = await loaded(FakeBucketListInteractor(snapshot: BucketFixtures.snapshot([])))

        viewModel.newBucket()

        XCTAssertEqual(viewModel.presented, .bucketName(.create))
    }

    func test_BT_AC3_rename_presentsBucketNameSheet_prefilledWithCurrentName() async {
        // Given Work is listed; When "Rename" is chosen on it; Then S-09 opens in rename mode with "Work".
        let viewModel = await loaded(FakeBucketListInteractor(snapshot: BucketFixtures.snapshot([(inbox, 0), (work, 2)])))

        viewModel.rename(work.id)

        XCTAssertEqual(viewModel.presented, .bucketName(.rename(work.id, currentName: "Work")))
    }

    func test_BT_AC17_newTask_presentsTaskEditorFromMyBuckets() async {
        // Given the first-launch list; When "+" or the invitation's "New task" is tapped;
        // Then the task editor opens in new mode with origin My Buckets.
        let viewModel = await loaded(FakeBucketListInteractor(snapshot: BucketFixtures.snapshot([(inbox, 0)])))

        viewModel.newTask()

        XCTAssertEqual(viewModel.presented, .taskEditor(TaskEditorLaunch(mode: .new(.myBuckets))))
    }
}
