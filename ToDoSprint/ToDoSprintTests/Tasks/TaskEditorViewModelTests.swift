import Foundation
import XCTest
@testable import ToDoSprint

/// TaskEditorViewModel (S-05 new and edit, BT TSD 8.4, BT UX 6, APP-FLOW S-05, O-5, O-7) with
/// FakeTaskEditorInteractor. Today is Thu 3 Jan 2030; dates pinned to en_GB.
@MainActor
final class TaskEditorViewModelTests: XCTestCase {

    private typealias F = TasksFixtures

    private let couldNotSave = SaveErrorAlert(title: "Couldn't save", message: "Your changes are still here. Try again.")

    private func context(default bucketID: BucketID? = TasksFixtures.inbox.id,
                         buckets: [Bucket] = TasksFixtures.allBuckets,
                         today: CalendarDay = TasksFixtures.today) -> NewTaskContext {
        NewTaskContext(today: today, buckets: buckets, defaultBucketID: bucketID)
    }

    private func editSnapshot(_ task: ToDoSprint.Task, bucketName: String) -> TaskEditorSnapshot {
        TaskEditorSnapshot(today: F.today, placedTask: PlacedTask(task: task, bucketName: bucketName), buckets: F.allBuckets)
    }

    /// A new-mode editor that has received `context`.
    private func makeNew(
        origin: TaskEditorOrigin = .myBuckets,
        context: NewTaskContext? = nil
    ) async -> (TaskEditorViewModel, FakeTaskEditorInteractor, _Concurrency.Task<Void, Never>) {
        let fake = FakeTaskEditorInteractor(context: context ?? self.context())
        let viewModel = TaskEditorViewModel(interactor: fake, mode: .new(origin), locale: Fixtures.gbLocale)
        let loading = _Concurrency.Task { await viewModel.load() }
        let loaded = await waitUntil { viewModel.calendarLowerBound != nil }
        XCTAssertTrue(loaded, "the new-task context never loaded")
        return (viewModel, fake, loading)
    }

    /// An edit-mode editor that has received the snapshot of `task`.
    private func makeEdit(
        _ task: ToDoSprint.Task = TasksFixtures.callBank,
        bucketName: String = "Work"
    ) async -> (TaskEditorViewModel, FakeTaskEditorInteractor, _Concurrency.Task<Void, Never>) {
        let fake = FakeTaskEditorInteractor(snapshot: .some(editSnapshot(task, bucketName: bucketName)))
        let viewModel = TaskEditorViewModel(interactor: fake, mode: .edit(task.id), locale: Fixtures.gbLocale)
        let loading = _Concurrency.Task { await viewModel.load() }
        let loaded = await waitUntil { viewModel.title == task.title && viewModel.calendarLowerBound != nil }
        XCTAssertTrue(loaded, "the edit snapshot never loaded")
        return (viewModel, fake, loading)
    }

    private func validation(_ issues: TaskValidationIssue...) -> TaskValidationError {
        TaskValidationError(issues: Set(issues))
    }

    // MARK: New mode defaults (AC-6)

    func test_BT_AC6_newTask_defaults_1h_someday_defaultBucket_noDate() async {
        // Given the editor opens from My Buckets with default bucket Inbox;
        // Then title empty, effort 1, Someday, no day, bucket Inbox; chips "1h", "Someday", "Inbox"; nothing to save yet.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }

        XCTAssertEqual(fake.contextOrigins, [.myBuckets])
        XCTAssertEqual(viewModel.title, "")
        XCTAssertEqual(viewModel.effort, .default)
        XCTAssertEqual(viewModel.deadlineKind, .someday)
        XCTAssertNil(viewModel.deadlineDay)
        XCTAssertEqual(viewModel.bucketID, F.inbox.id)
        XCTAssertEqual(viewModel.effortChipText, "1h")
        XCTAssertEqual(viewModel.deadlineChipText, "Someday")
        XCTAssertEqual(viewModel.bucketChipText, "Inbox")
        XCTAssertNil(viewModel.deadlineFooterText)
        XCTAssertNil(viewModel.titleCounterText)
        XCTAssertNil(viewModel.titleMessage)
        XCTAssertNil(viewModel.deadlineMessage)
        XCTAssertFalse(viewModel.isNewBucketNameShown)
        XCTAssertFalse(viewModel.isDeadlineSectionExpanded)
        XCTAssertFalse(viewModel.hasUnsavedChanges)
        XCTAssertNil(viewModel.alert)
        XCTAssertNil(viewModel.discardPrompt)
        XCTAssertFalse(viewModel.didClose)
    }

    func test_BT_AC6_newTask_titleAndCaption() async {
        // Given a new-task editor from My Buckets; Then "New task" and the caption
        // "Saved to the bucket. Add it to a sprint whenever you like."
        let (viewModel, _, loading) = await makeNew()
        defer { loading.cancel() }
        XCTAssertEqual(viewModel.navigationTitle, "New task")
        XCTAssertEqual(viewModel.caption, "Saved to the bucket. Add it to a sprint whenever you like.")
    }

    func test_BT_AC12_newTask_bucketOptions_inCreationOrder() async {
        // Given buckets Inbox, Work, Home; Then the bucket menu lists them in creation order.
        let (viewModel, _, loading) = await makeNew()
        defer { loading.cancel() }
        XCTAssertEqual(viewModel.bucketOptions, [BucketOption(id: F.inbox.id, name: "Inbox"),
                                                 BucketOption(id: F.work.id, name: "Work"),
                                                 BucketOption(id: F.home.id, name: "Home")])
    }

    func test_BT_AC6_saveTitleOnly_createsWithDefaults_andCloses() async {
        // Given the default editor; When "Call bank" is typed and saved;
        // Then createTask gets effort 1, Someday, no day, Inbox, no inline bucket name, origin My Buckets; the sheet closes.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }

        viewModel.title = "Call bank"
        await viewModel.save()

        XCTAssertEqual(fake.createCalls, [FakeTaskEditorInteractor.CreateCall(
            draft: TaskDraft(title: "Call bank", effort: .default, deadlineKind: .someday, deadlineDay: nil, bucketID: F.inbox.id),
            newBucketName: nil, origin: .myBuckets)])
        XCTAssertTrue(viewModel.didClose)
        XCTAssertNil(viewModel.alert)
    }

    func test_BT_AC49_save_typedTitleNotRewritten_trimmedValueIsWhatIsSaved() async {
        // Given the title "  Call bank " is typed; When saved; Then the field still holds the typed text
        // and the draft sent trims to "Call bank" (the interactor saves it trimmed).
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }

        viewModel.title = "  Call bank "
        await viewModel.save()

        XCTAssertEqual(fake.createCalls.first?.draft.title.trimmingCharacters(in: .whitespacesAndNewlines), "Call bank")
        XCTAssertTrue(viewModel.didClose)
    }

    // MARK: AC-12 origin bucket preselected and changeable

    func test_BT_AC12_fromBucketDetail_preselectsThatBucket_andCanChange() async {
        // Given the editor opened from Work's detail (context default Work);
        // Then the chip reads "Work"; When Home is chosen and the task saved;
        // Then the chip reads "Home" and createTask gets Home with origin .bucketDetail(Work).
        let (viewModel, fake, loading) = await makeNew(origin: .bucketDetail(F.work.id), context: context(default: F.work.id))
        defer { loading.cancel() }

        XCTAssertEqual(fake.contextOrigins, [.bucketDetail(F.work.id)])
        XCTAssertEqual(viewModel.bucketID, F.work.id)
        XCTAssertEqual(viewModel.bucketChipText, "Work")

        viewModel.selectBucket(F.home.id)
        XCTAssertEqual(viewModel.bucketChipText, "Home")

        viewModel.title = "Renew passport"
        await viewModel.save()

        XCTAssertEqual(fake.createCalls.first?.draft.bucketID, F.home.id)
        XCTAssertEqual(fake.createCalls.first?.origin, .bucketDetail(F.work.id))
    }

    // MARK: Effort (AC-8)

    func test_BT_AC8_effortOptions_1hTo9h_and10hPlus() async {
        // Given the editor; Then ten effort options 1...10 titled "1h" ... "9h", "10h+".
        let (viewModel, _, loading) = await makeNew()
        defer { loading.cancel() }

        XCTAssertEqual(viewModel.effortOptions.map(\.effort.points), Array(1...10))
        XCTAssertEqual(viewModel.effortOptions.map(\.title), ["1h", "2h", "3h", "4h", "5h", "6h", "7h", "8h", "9h", "10h+"])
        XCTAssertEqual(viewModel.effortOptions.map(\.id), Array(1...10))
    }

    func test_BT_AC8_effortOptions_accessibilityLabels() async {
        // Given the effort options; Then VoiceOver reads "1 hour", "2 hours" ... "9 hours", "10 hours or more".
        let (viewModel, _, loading) = await makeNew()
        defer { loading.cancel() }

        let expected = ["1 hour"] + (2...9).map { "\($0) hours" } + ["10 hours or more"]
        XCTAssertEqual(viewModel.effortOptions.map(\.accessibilityLabel), expected)
    }

    func test_BT_AC8_selectEffort_updatesChip_andDraft() async {
        // Given the editor; When 2h, then 10h+ is chosen; Then the chip reads "2h", then "10h+", and the draft carries 10.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }

        viewModel.selectEffort(F.effort(2))
        XCTAssertEqual(viewModel.effortChipText, "2h")
        viewModel.selectEffort(F.effort(10))
        XCTAssertEqual(viewModel.effortChipText, "10h+")
        XCTAssertEqual(viewModel.effort.points, 10)

        viewModel.title = "Tax return"
        await viewModel.save()
        XCTAssertEqual(fake.createCalls.first?.draft.effort.points, 10)
    }

    // MARK: Deadline (AC-9, AC-10, AC-11, AC-24, AC-26 footer)

    func test_BT_AC9_firmWithoutDay_chipPickADate_footerShown() async {
        // Given the editor; When Firm is chosen with no day; Then the chip reads "Firm · Pick a date"
        // and the footer "Firm deadlines are labelled." shows.
        let (viewModel, _, loading) = await makeNew()
        defer { loading.cancel() }

        viewModel.selectDeadlineKind(.firm)

        XCTAssertEqual(viewModel.deadlineKind, .firm)
        XCTAssertNil(viewModel.deadlineDay, "no day is preselected")
        XCTAssertEqual(viewModel.deadlineChipText, "Firm · Pick a date")
        XCTAssertEqual(viewModel.deadlineFooterText, "Firm deadlines are labelled.")
    }

    func test_BT_AC9_firmWithDay_chipShowsShortDate() async {
        // Given Firm chosen; When Thu 10 Jan is picked; Then the chip reads "Firm · Thu 10 Jan".
        let (viewModel, _, loading) = await makeNew()
        defer { loading.cancel() }

        viewModel.selectDeadlineKind(.firm)
        viewModel.selectDeadlineDay(F.thu10Jan)

        XCTAssertEqual(viewModel.deadlineDay, F.thu10Jan)
        XCTAssertEqual(viewModel.deadlineChipText, "Firm · Thu 10 Jan")
    }

    func test_BT_AC9_softWithDay_chipAndFooter() async {
        // Given Soft chosen and Wed 16 Jan picked; Then "Soft · Wed 16 Jan" and the same footer (shown for Firm or Soft).
        let (viewModel, _, loading) = await makeNew()
        defer { loading.cancel() }

        viewModel.selectDeadlineKind(.soft)
        XCTAssertEqual(viewModel.deadlineChipText, "Soft · Pick a date")
        viewModel.selectDeadlineDay(F.wed16Jan)

        XCTAssertEqual(viewModel.deadlineChipText, "Soft · Wed 16 Jan")
        XCTAssertEqual(viewModel.deadlineFooterText, "Firm deadlines are labelled.")
    }

    func test_BT_AC10_selectSomeday_clearsDay_hidesFooter() async {
        // Given Firm due Thu 10 Jan chosen; When Someday is chosen; Then no day, chip "Someday", no footer;
        // When saved; Then the draft carries Someday and no day.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }

        viewModel.selectDeadlineKind(.firm)
        viewModel.selectDeadlineDay(F.thu10Jan)
        viewModel.selectDeadlineKind(.someday)

        XCTAssertNil(viewModel.deadlineDay)
        XCTAssertEqual(viewModel.deadlineChipText, "Someday")
        XCTAssertNil(viewModel.deadlineFooterText)

        viewModel.title = "Call bank"
        await viewModel.save()
        XCTAssertEqual(fake.createCalls.first?.draft.deadlineKind, .someday)
        XCTAssertNil(fake.createCalls.first?.draft.deadlineDay)
    }

    func test_BT_AC9_firmToSoft_keepsTheChosenDay() async {
        // Given Firm due Thu 10 Jan; When Soft is chosen; Then the day stays and the chip reads "Soft · Thu 10 Jan".
        let (viewModel, _, loading) = await makeNew()
        defer { loading.cancel() }

        viewModel.selectDeadlineKind(.firm)
        viewModel.selectDeadlineDay(F.thu10Jan)
        viewModel.selectDeadlineKind(.soft)

        XCTAssertEqual(viewModel.deadlineDay, F.thu10Jan)
        XCTAssertEqual(viewModel.deadlineChipText, "Soft · Thu 10 Jan")
    }

    func test_BT_deadlineSection_chipTogglesInlineSection() async {
        // Given the section is collapsed; When the Deadline chip is tapped twice; Then it expands, then collapses.
        let (viewModel, _, loading) = await makeNew()
        defer { loading.cancel() }

        XCTAssertFalse(viewModel.isDeadlineSectionExpanded)
        viewModel.toggleDeadlineSection()
        XCTAssertTrue(viewModel.isDeadlineSectionExpanded)
        viewModel.toggleDeadlineSection()
        XCTAssertFalse(viewModel.isDeadlineSectionExpanded)
    }

    func test_BT_AC24_calendarLowerBound_isToday() async {
        // Given today is Thu 3 Jan 2030; Then the calendar's first available day is Thu 3 Jan (days before are unavailable).
        let (viewModel, _, loading) = await makeNew()
        defer { loading.cancel() }
        XCTAssertEqual(viewModel.calendarLowerBound, F.today)
    }

    func test_BT_AC24_calendarLowerBound_followsTheNewToday() async {
        // Given the editor is open on Thu 3 Jan; When the day changes to Fri 4 Jan (a new context arrives);
        // Then the calendar limit moves to Fri 4 Jan.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }

        fake.sendContext(context(today: F.tomorrow))
        let moved = await waitUntil { viewModel.calendarLowerBound == F.tomorrow }

        XCTAssertTrue(moved)
    }

    func test_BT_AC14_editMode_calendarLowerBound_isToday() async {
        // Given an edit sheet of "Call bank" with today Thu 3 Jan; Then the calendar limit is Thu 3 Jan.
        let (viewModel, _, loading) = await makeEdit()
        defer { loading.cancel() }
        XCTAssertEqual(viewModel.calendarLowerBound, F.today)
    }

    // MARK: Validation messages (AC-7, AC-9, AC-23, AC-24)

    func test_BT_AC7_save_emptyTitle_showsAddATitle_staysOpen() async {
        // Given nothing typed; When Save is tapped; Then "Add a title to save." shows, nothing is created, the sheet stays.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }
        fake.createErrors = [validation(.titleEmpty)]

        await viewModel.save()

        XCTAssertEqual(viewModel.titleMessage, "Add a title to save.")
        XCTAssertFalse(viewModel.didClose)
        XCTAssertNil(viewModel.alert)
    }

    func test_BT_AC7_save_spacesOnlyTitle_showsAddATitle_spacesKept() async {
        // Given a title of only spaces; When saved; Then "Add a title to save." and the spaces stay as typed.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }
        fake.createErrors = [validation(.titleEmpty)]

        viewModel.title = "   "
        await viewModel.save()

        XCTAssertEqual(viewModel.titleMessage, "Add a title to save.")
        XCTAssertEqual(viewModel.title, "   ")
        XCTAssertFalse(viewModel.didClose)
    }

    func test_BT_AC23_save_titleTooLong_showsLimitMessage_counterStays() async {
        // Given a 121-character title; When saved; Then "Titles can be up to 120 characters.", the counter
        // reads "121 of 120", the text is kept and the sheet stays.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }
        fake.createErrors = [validation(.titleTooLong(limit: 120))]

        viewModel.title = F.title(length: 121)
        await viewModel.save()

        XCTAssertEqual(viewModel.titleMessage, "Titles can be up to 120 characters.")
        XCTAssertEqual(viewModel.titleCounterText, "121 of 120")
        XCTAssertEqual(viewModel.title, F.title(length: 121))
        XCTAssertFalse(viewModel.didClose)
    }

    func test_BT_AC9_save_firmWithoutDate_showsPickADate_expandsSection() async {
        // Given "Call bank" with Firm and no date, section collapsed; When saved;
        // Then "Pick a date for a Firm or Soft deadline.", the deadline section opens, nothing closes.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }
        fake.createErrors = [validation(.deadlineDateRequired)]

        viewModel.title = "Call bank"
        viewModel.selectDeadlineKind(.firm)
        viewModel.isDeadlineSectionExpanded = false
        await viewModel.save()

        XCTAssertEqual(viewModel.deadlineMessage, "Pick a date for a Firm or Soft deadline.")
        XCTAssertTrue(viewModel.isDeadlineSectionExpanded)
        XCTAssertNil(viewModel.titleMessage)
        XCTAssertFalse(viewModel.didClose)
        XCTAssertEqual(viewModel.deadlineKind, .firm)
    }

    func test_BT_AC24_save_dateNowInPast_showsPickTodayOrLater() async {
        // Given a Soft date that became past while the sheet was open; When saved;
        // Then "Pick today or a later date." and the chosen day stays.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }
        fake.createErrors = [validation(.deadlineDateInPast)]

        viewModel.title = "Call bank"
        viewModel.selectDeadlineKind(.soft)
        viewModel.selectDeadlineDay(F.today)
        await viewModel.save()

        XCTAssertEqual(viewModel.deadlineMessage, "Pick today or a later date.")
        XCTAssertEqual(viewModel.deadlineDay, F.today)
        XCTAssertFalse(viewModel.didClose)
    }

    func test_BT_AC7_AC9_save_bothIssues_showBothMessages() async {
        // Given an empty title and Firm without a date; When saved; Then both the title and the deadline messages show.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }
        fake.createErrors = [validation(.titleEmpty, .deadlineDateRequired)]

        viewModel.selectDeadlineKind(.firm)
        await viewModel.save()

        XCTAssertEqual(viewModel.titleMessage, "Add a title to save.")
        XCTAssertEqual(viewModel.deadlineMessage, "Pick a date for a Firm or Soft deadline.")
    }

    func test_BT_AC7_save_afterFixingTitle_succeeds_andCloses() async {
        // Given the empty-title message is showing; When a title is typed and saved again; Then the sheet closes.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }
        fake.createErrors = [validation(.titleEmpty)]
        await viewModel.save()
        XCTAssertEqual(viewModel.titleMessage, "Add a title to save.")

        viewModel.title = "Call bank"
        await viewModel.save()

        XCTAssertTrue(viewModel.didClose)
        XCTAssertEqual(fake.createCalls.last?.draft.title, "Call bank")
    }

    // MARK: Title counter (AC-23, DP-3)

    func test_BT_AC23_titleCounter_from110of120_keepsCountingAbove() {
        // Given titles of 0, 109, 110, 112, 120, 126 characters, and 109 characters with surrounding spaces;
        // Then no counter below 110; "110 of 120", "112 of 120", "120 of 120", "126 of 120"; spaces are not counted.
        let viewModel = TaskEditorViewModel(interactor: FakeTaskEditorInteractor(context: context()),
                                            mode: .new(.myBuckets), locale: Fixtures.gbLocale)
        let rows: [(String, String?)] = [
            ("", nil),
            (F.title(length: 109), nil),
            ("   " + F.title(length: 109) + "   ", nil),
            (F.title(length: 110), "110 of 120"),
            (F.title(length: 112), "112 of 120"),
            (F.title(length: 120), "120 of 120"),
            (F.title(length: 126), "126 of 120"),
        ]
        for (title, expected) in rows {
            viewModel.title = title
            XCTAssertEqual(viewModel.titleCounterText, expected, "title of \(title.count) characters")
        }
    }

    // MARK: Save failure (AC-20, O-5)

    func test_BT_AC20_saveFails_showsAlert_keepsEveryField() async {
        // Given "Call bank", 3h, Firm due Thu 10 Jan, Work; When the save fails with saveFailed;
        // Then O-5 "Couldn't save" / "Your changes are still here. Try again." shows and every field keeps its value.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }
        fake.createErrors = [PersistenceError.saveFailed]

        viewModel.title = "Call bank"
        viewModel.selectEffort(F.effort(3))
        viewModel.selectDeadlineKind(.firm)
        viewModel.selectDeadlineDay(F.thu10Jan)
        viewModel.selectBucket(F.work.id)
        await viewModel.save()

        XCTAssertEqual(viewModel.alert, couldNotSave)
        XCTAssertFalse(viewModel.didClose)
        XCTAssertEqual(viewModel.title, "Call bank")
        XCTAssertEqual(viewModel.effort.points, 3)
        XCTAssertEqual(viewModel.deadlineKind, .firm)
        XCTAssertEqual(viewModel.deadlineDay, F.thu10Jan)
        XCTAssertEqual(viewModel.bucketID, F.work.id)
    }

    func test_BT_AC20_tryAgain_repeatsTheSameDraft_andCloses() async {
        // Given a failed save; When "Try Again" is tapped and the save succeeds;
        // Then createTask was called twice with the same draft, the alert is gone and the sheet closes.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }
        fake.createErrors = [PersistenceError.saveFailed]

        viewModel.title = "Call bank"
        viewModel.selectEffort(F.effort(2))
        await viewModel.save()
        await viewModel.retryAfterAlert()

        XCTAssertEqual(fake.createCalls.count, 2)
        XCTAssertEqual(fake.createCalls.first, fake.createCalls.last)
        XCTAssertNil(viewModel.alert)
        XCTAssertTrue(viewModel.didClose)
    }

    func test_BT_AC20_ok_dismissesAlert_keepsText() async {
        // Given a failed save; When "OK" is tapped; Then the alert goes, the text stays and the sheet stays open.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }
        fake.createErrors = [PersistenceError.saveFailed]

        viewModel.title = "Call bank"
        await viewModel.save()
        viewModel.dismissAlert()

        XCTAssertNil(viewModel.alert)
        XCTAssertEqual(viewModel.title, "Call bank")
        XCTAssertFalse(viewModel.didClose)
    }

    func test_BT_AC20_editMode_saveFails_showsAlert_keepsEdits() async {
        // Given the edit sheet of "Call bank" with the title changed to "Call the bank"; When the update fails;
        // Then O-5 shows and the typed title stays.
        let (viewModel, fake, loading) = await makeEdit()
        defer { loading.cancel() }
        fake.updateErrors = [PersistenceError.saveFailed]

        viewModel.title = "Call the bank"
        await viewModel.save()

        XCTAssertEqual(viewModel.alert, couldNotSave)
        XCTAssertEqual(viewModel.title, "Call the bank")
        XCTAssertFalse(viewModel.didClose)
    }

    // MARK: Discard (O-7)

    func test_BT_discard_newUnchanged_cancelClosesAtOnce() async {
        // Given a new-task editor with nothing typed or changed; When Cancel; Then it closes with no prompt.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }

        viewModel.cancel()

        XCTAssertNil(viewModel.discardPrompt)
        XCTAssertTrue(viewModel.didClose)
        XCTAssertTrue(fake.createCalls.isEmpty)
    }

    func test_BT_discard_newWithTypedTitle_asksDiscardThisTask() async {
        // Given "Call bank" typed; When Cancel; Then O-7 "Discard this task?" with "Discard" / "Keep Editing"; still open.
        let (viewModel, _, loading) = await makeNew()
        defer { loading.cancel() }

        viewModel.title = "Call bank"
        XCTAssertTrue(viewModel.hasUnsavedChanges)
        viewModel.cancel()

        XCTAssertEqual(viewModel.discardPrompt, DiscardPrompt(title: "Discard this task?", discardTitle: "Discard",
                                                              keepEditingTitle: "Keep Editing"))
        XCTAssertFalse(viewModel.didClose)
    }

    func test_BT_discard_newWithChangedChip_asksToo() async {
        // Given only the effort chip changed (no title); When Cancel; Then O-7 "Discard this task?".
        let (viewModel, _, loading) = await makeNew()
        defer { loading.cancel() }

        viewModel.selectEffort(F.effort(2))
        XCTAssertTrue(viewModel.hasUnsavedChanges)
        viewModel.cancel()

        XCTAssertEqual(viewModel.discardPrompt, .newTask)
    }

    func test_BT_discard_newWithChangedBucket_asksToo() async {
        // Given only the bucket chip changed to Home; When Cancel; Then O-7 "Discard this task?".
        let (viewModel, _, loading) = await makeNew()
        defer { loading.cancel() }

        viewModel.selectBucket(F.home.id)
        viewModel.cancel()

        XCTAssertEqual(viewModel.discardPrompt, .newTask)
    }

    func test_BT_discard_keepEditing_keepsTextAndStaysOpen() async {
        // Given O-7 is showing for "Call bank"; When "Keep Editing"; Then the prompt goes, the title stays, still open.
        let (viewModel, _, loading) = await makeNew()
        defer { loading.cancel() }

        viewModel.title = "Call bank"
        viewModel.cancel()
        viewModel.keepEditing()

        XCTAssertNil(viewModel.discardPrompt)
        XCTAssertEqual(viewModel.title, "Call bank")
        XCTAssertFalse(viewModel.didClose)
    }

    func test_BT_discard_confirm_closesWithoutSaving() async {
        // Given O-7 is showing; When "Discard"; Then the sheet closes and nothing is created.
        let (viewModel, fake, loading) = await makeNew()
        defer { loading.cancel() }

        viewModel.title = "Call bank"
        viewModel.cancel()
        viewModel.confirmDiscard()

        XCTAssertTrue(viewModel.didClose)
        XCTAssertTrue(fake.createCalls.isEmpty)
    }

    func test_BT_discard_editUnchanged_cancelClosesAtOnce() async {
        // Given an edit sheet with nothing changed; When Cancel; Then it closes with no prompt.
        let (viewModel, fake, loading) = await makeEdit()
        defer { loading.cancel() }

        XCTAssertFalse(viewModel.hasUnsavedChanges)
        viewModel.cancel()

        XCTAssertNil(viewModel.discardPrompt)
        XCTAssertTrue(viewModel.didClose)
        XCTAssertTrue(fake.updateCalls.isEmpty)
    }

    func test_BT_discard_editChanged_asksDiscardYourChanges() async {
        // Given the edit sheet with the effort changed; When Cancel;
        // Then O-7 "Discard your changes?" with "Discard Changes" / "Keep Editing".
        let (viewModel, _, loading) = await makeEdit()
        defer { loading.cancel() }

        viewModel.selectEffort(F.effort(5))
        viewModel.cancel()

        XCTAssertEqual(viewModel.discardPrompt, DiscardPrompt(title: "Discard your changes?", discardTitle: "Discard Changes",
                                                              keepEditingTitle: "Keep Editing"))
        XCTAssertFalse(viewModel.didClose)
    }

    // MARK: Edit mode (AC-11, AC-13, AC-14)

    func test_BT_AC14_editMode_showsSavedValues() async {
        // Given "Call bank", 2h, Firm due Thu 10 Jan, in Work; When the edit sheet loads;
        // Then "Edit task", the saved values, chips "2h", "Firm · Thu 10 Jan", "Work", no caption.
        let (viewModel, fake, loading) = await makeEdit()
        defer { loading.cancel() }

        XCTAssertEqual(fake.snapshotTaskIDs, [F.callBank.id])
        XCTAssertEqual(viewModel.navigationTitle, "Edit task")
        XCTAssertEqual(viewModel.title, "Call bank")
        XCTAssertEqual(viewModel.effort.points, 2)
        XCTAssertEqual(viewModel.deadlineKind, .firm)
        XCTAssertEqual(viewModel.deadlineDay, F.thu10Jan)
        XCTAssertEqual(viewModel.bucketID, F.work.id)
        XCTAssertEqual(viewModel.effortChipText, "2h")
        XCTAssertEqual(viewModel.deadlineChipText, "Firm · Thu 10 Jan")
        XCTAssertEqual(viewModel.bucketChipText, "Work")
        XCTAssertEqual(viewModel.deadlineFooterText, "Firm deadlines are labelled.")
        XCTAssertNil(viewModel.caption)
        XCTAssertFalse(viewModel.isNewBucketNameShown)
    }

    func test_BT_AC14_editMode_saveAllFields_sendsUpdate_andCloses() async {
        // Given the edit sheet of "Call bank"; When title, effort, type and date are changed and saved;
        // Then updateTask gets the task id and the new draft; the sheet closes.
        let (viewModel, fake, loading) = await makeEdit()
        defer { loading.cancel() }

        viewModel.title = "Call the bank"
        viewModel.selectEffort(F.effort(3))
        viewModel.selectDeadlineKind(.soft)
        viewModel.selectDeadlineDay(F.wed16Jan)
        await viewModel.save()

        XCTAssertEqual(fake.updateCalls, [FakeTaskEditorInteractor.UpdateCall(
            taskID: F.callBank.id,
            draft: TaskDraft(title: "Call the bank", effort: F.effort(3), deadlineKind: .soft, deadlineDay: F.wed16Jan,
                             bucketID: F.work.id))])
        XCTAssertTrue(fake.createCalls.isEmpty)
        XCTAssertTrue(viewModel.didClose)
    }

    func test_BT_AC11_editMode_firmToSomeday_sendsNoDate() async {
        // Given "Call bank" Firm due Thu 10 Jan; When Someday is chosen and saved;
        // Then the chip reads "Someday" and the draft has Someday and no day.
        let (viewModel, fake, loading) = await makeEdit()
        defer { loading.cancel() }

        viewModel.selectDeadlineKind(.someday)
        XCTAssertEqual(viewModel.deadlineChipText, "Someday")
        XCTAssertNil(viewModel.deadlineDay)
        await viewModel.save()

        XCTAssertEqual(fake.updateCalls.first?.draft.deadlineKind, .someday)
        XCTAssertNil(fake.updateCalls.first?.draft.deadlineDay)
    }

    func test_BT_AC13_editMode_moveBucket_onlyBucketChanges() async {
        // Given "Call bank" in Work; When Home is chosen and saved;
        // Then the draft carries Home with the saved title, effort and deadline unchanged.
        let (viewModel, fake, loading) = await makeEdit()
        defer { loading.cancel() }

        viewModel.selectBucket(F.home.id)
        XCTAssertEqual(viewModel.bucketChipText, "Home")
        await viewModel.save()

        XCTAssertEqual(fake.updateCalls.first?.draft, TaskDraft(title: "Call bank", effort: F.effort(2), deadlineKind: .firm,
                                                                deadlineDay: F.thu10Jan, bucketID: F.home.id))
    }

    func test_BT_AC9_editMode_somedayToFirm_requiresDate() async {
        // Given "Book dentist" (Someday); When Firm is chosen and saved without a date;
        // Then "Pick a date for a Firm or Soft deadline." and the sheet stays.
        let (viewModel, fake, loading) = await makeEdit(F.bookDentist, bucketName: "Home")
        defer { loading.cancel() }
        fake.updateErrors = [validation(.deadlineDateRequired)]

        viewModel.selectDeadlineKind(.firm)
        XCTAssertEqual(viewModel.deadlineChipText, "Firm · Pick a date")
        await viewModel.save()

        XCTAssertEqual(viewModel.deadlineMessage, "Pick a date for a Firm or Soft deadline.")
        XCTAssertFalse(viewModel.didClose)
    }

    func test_BT_editMode_taskDeletedElsewhere_closes() async {
        // Given the edit sheet of "Call bank" is open; When the task is deleted elsewhere (nil snapshot); Then it closes.
        let (viewModel, fake, loading) = await makeEdit()
        defer { loading.cancel() }

        fake.sendSnapshot(nil)
        let closed = await waitUntil { viewModel.didClose }

        XCTAssertTrue(closed)
    }

    // MARK: No bucket, inline bucket name (AC-30)

    func test_BT_AC30_noBucket_showsInlineNameField_prefilledInbox() async {
        // Given every bucket was deleted (no default); When the editor opens;
        // Then the inline "New bucket name" field shows, prefilled "Inbox", and no bucket is selected.
        let (viewModel, _, loading) = await makeNew(context: context(default: nil, buckets: []))
        defer { loading.cancel() }

        XCTAssertTrue(viewModel.isNewBucketNameShown)
        XCTAssertEqual(viewModel.newBucketName, "Inbox")
        XCTAssertNil(viewModel.bucketID)
        XCTAssertTrue(viewModel.bucketOptions.isEmpty)
    }

    func test_BT_AC30_noBucket_save_sendsInlineName_andCloses() async {
        // Given no bucket and the inline name changed to "Home"; When "Call bank" is saved;
        // Then createTask gets no bucket id and the name "Home"; the sheet closes.
        let (viewModel, fake, loading) = await makeNew(context: context(default: nil, buckets: []))
        defer { loading.cancel() }

        viewModel.newBucketName = "Home"
        viewModel.title = "Call bank"
        await viewModel.save()

        XCTAssertNil(fake.createCalls.first?.draft.bucketID)
        XCTAssertEqual(fake.createCalls.first?.newBucketName, "Home")
        XCTAssertTrue(viewModel.didClose)
    }

    func test_BT_AC30_inlineBucketName_errors_useBucketNameMessages() async {
        // Given no bucket; When the save fails with each BucketNameError;
        // Then the S-09 message shows under the inline field and the sheet stays.
        let cases: [(BucketNameError, String)] = [
            (.empty, "Add a name."),
            (.tooLong(limit: 40), "Names can be up to 40 characters."),
            (.reserved, "“Expired” is used by the app. Pick another name."),
            (.duplicate(existingName: "Work"), "You already have a bucket called “Work”."),
        ]
        for (error, message) in cases {
            let (viewModel, fake, loading) = await makeNew(context: context(default: nil, buckets: []))
            fake.createErrors = [error]
            viewModel.title = "Call bank"
            await viewModel.save()

            XCTAssertEqual(viewModel.bucketNameMessage, message, "\(error)")
            XCTAssertFalse(viewModel.didClose, "\(error)")
            XCTAssertEqual(viewModel.title, "Call bank", "\(error)")
            loading.cancel()
        }
    }

    func test_BT_AC30_AC23_inlineBucketNameCounter_from30of40() async {
        // Given no bucket; When the inline name has 29, 30 and 41 characters;
        // Then no counter, "30 of 40", "41 of 40".
        let (viewModel, _, loading) = await makeNew(context: context(default: nil, buckets: []))
        defer { loading.cancel() }

        viewModel.newBucketName = String(repeating: "b", count: 29)
        XCTAssertNil(viewModel.newBucketNameCounterText)
        viewModel.newBucketName = String(repeating: "b", count: 30)
        XCTAssertEqual(viewModel.newBucketNameCounterText, "30 of 40")
        viewModel.newBucketName = String(repeating: "b", count: 41)
        XCTAssertEqual(viewModel.newBucketNameCounterText, "41 of 40")
    }
}
