import Foundation
import XCTest
@testable import ToDoSprint

/// ExtendViewModel (S-11; EX TSD 8.4) with FakeExtendInteractor and a recording `ExtendHost`.
/// Today is Wed 9 Jan 2030; dates pinned to en_GB.
@MainActor
final class ExtendViewModelTests: XCTestCase {

    private typealias X = ExpiredFixtures

    private let nothingChanged = SaveErrorAlert(title: "Couldn't save", message: "Nothing was changed. Try again.")
    private let dateStillSelected = SaveErrorAlert(title: "Couldn't save", message: "Your date is still selected. Try again.")

    private struct BeforeApplyFailure: Error {}

    private func snapshot(
        _ task: ToDoSprint.Task = ExpiredFixtures.submitExpenses,
        kind: DatedDeadlineKind = .firm,
        bucketName: String = "Work",
        today: CalendarDay = ExpiredFixtures.today
    ) -> ExtendSnapshot {
        ExtendSnapshot(
            today: today,
            taskID: task.id,
            title: task.title,
            currentKind: kind,
            expiredDeadlineDay: task.deadline.day ?? X.mon7Jan,
            bucketName: bucketName,
            quickDays: ExtendQuickDays(plusOneDay: today.adding(days: 1), plusOneWeek: today.adding(days: 7)),
            earliestDay: today
        )
    }

    private func sheetHost(finished: (() -> Void)? = nil) -> ExtendHost {
        ExtendHost(presentation: .sheet, beforeApply: nil, finish: { finished?() })
    }

    private func display(_ viewModel: ExtendViewModel) -> ExtendDisplay? {
        guard case .ready(let display) = viewModel.state else { return nil }
        return display
    }

    private func makeLoaded(
        snapshot initial: ExtendSnapshot? = nil,
        host: ExtendHost? = nil,
        events: ExtendEventLog = ExtendEventLog()
    ) async -> (ExtendViewModel, FakeExtendInteractor, _Concurrency.Task<Void, Never>) {
        let first = initial ?? snapshot()
        let fake = FakeExtendInteractor(snapshot: .some(first), events: events)
        let viewModel = ExtendViewModel(interactor: fake, taskID: first.taskID, host: host ?? sheetHost(),
                                        locale: Fixtures.gbLocale)
        let loading = _Concurrency.Task { await viewModel.load() }
        let loaded = await waitUntil { self.display(viewModel) != nil }
        XCTAssertTrue(loaded, "S-11 never loaded")
        return (viewModel, fake, loading)
    }

    // MARK: Initial state (AC-25, AC-27)

    func test_EX_AC25_AC27_initial_kindStartsAtTheTasksType_noDayPreselected_saveDisabled_nothingCalled() async {
        // Given a Firm task's snapshot; When S-11 loads;
        // Then the type is Firm, no day is chosen, Save is disabled, the calendar lower bound is today,
        // and nothing was extended (the app never suggests or applies a date on its own).
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        XCTAssertEqual(fake.subscribedTaskIDs, [X.submitExpenses.id])
        XCTAssertEqual(viewModel.kind, .firm)
        XCTAssertNil(viewModel.chosenDay)
        XCTAssertEqual(display(viewModel)?.isSaveEnabled, false)
        XCTAssertEqual(display(viewModel)?.calendarLowerBound, X.today)
        XCTAssertEqual(fake.extendCalls, [])
        XCTAssertNil(viewModel.inlineMessage)
        XCTAssertNil(viewModel.alert)
    }

    func test_EX_AC27_initial_softTaskStartsOnSoft() async {
        // Given a Soft task's snapshot; Then the type starts on Soft.
        let (viewModel, _, loading) = await makeLoaded(snapshot: snapshot(X.payInvoice, kind: .soft, bucketName: "Home"))
        defer { loading.cancel() }

        XCTAssertEqual(viewModel.kind, .soft)
    }

    // MARK: Quick options (AC-37, AC-27)

    func test_EX_AC37_plusOneDay_extendsWithTheCurrentTypeAndPlusOneDay() async {
        // When "+1 day" is tapped on a Firm task; Then extend is called once with Firm, +1 day.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        await viewModel.extendByOneDay()

        XCTAssertEqual(fake.extendCalls, [.init(taskID: X.submitExpenses.id, request: .dated(.firm, .plusOneDay))])
        XCTAssertEqual(viewModel.pendingRequest, .dated(.firm, .plusOneDay))
    }

    func test_EX_AC27_selectKind_savesNothing_thenPlusOneWeek_usesTheNewType() async {
        // Given a Firm task; When Soft is selected; Then nothing is called;
        // When "+1 week" is tapped; Then extend is called with Soft, +1 week.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        viewModel.selectKind(.soft)
        XCTAssertEqual(fake.extendCalls, [])
        XCTAssertEqual(viewModel.kind, .soft)

        await viewModel.extendByOneWeek()

        XCTAssertEqual(fake.extendCalls, [.init(taskID: X.submitExpenses.id, request: .dated(.soft, .plusOneWeek))])
    }

    // MARK: Chosen date (AC-9, AC-10)

    func test_EX_AC9_chooseADay_enablesSave_saveExtendsWithThatDay() async {
        // When the calendar is opened and Fri 18 Jan tapped; Then Save is enabled and nothing is called yet;
        // When Save is tapped; Then extend is called with Firm, chosen Fri 18 Jan.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        viewModel.toggleCalendar()
        XCTAssertTrue(viewModel.isCalendarExpanded)
        viewModel.chooseDay(X.fri18Jan)

        XCTAssertEqual(viewModel.chosenDay, X.fri18Jan)
        _ = await waitUntil { self.display(viewModel)?.isSaveEnabled == true }
        XCTAssertEqual(display(viewModel)?.isSaveEnabled, true)
        XCTAssertEqual(fake.extendCalls, [])

        await viewModel.saveChosenDay()

        XCTAssertEqual(fake.extendCalls, [.init(taskID: X.submitExpenses.id, request: .dated(.firm, .chosen(X.fri18Jan)))])
    }

    func test_EX_AC9_chosenToday_isAccepted() async {
        // When today (Wed 9 Jan) is chosen and saved; Then extend is called with that day, no message.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        viewModel.chooseDay(X.today)
        await viewModel.saveChosenDay()

        XCTAssertEqual(fake.extendCalls, [.init(taskID: X.submitExpenses.id, request: .dated(.firm, .chosen(X.today)))])
        XCTAssertNil(viewModel.inlineMessage)
    }

    func test_EX_AC10_dayBecamePastAfterMidnight_save_showsPickTodayOrLater_callsNothing_keepsTheChoice() async {
        // Given today (Wed 9 Jan) was tapped as Soft, then midnight passes (new snapshot: today Thu 10 Jan);
        // When Save is tapped;
        // Then "Pick today or a later date." shows, extend is not called, the day and type stay selected,
        // and the calendar lower bound moved to Thu 10 Jan.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }
        viewModel.selectKind(.soft)
        viewModel.chooseDay(X.today)

        fake.send(snapshot(today: X.tomorrow))
        _ = await waitUntil { self.display(viewModel)?.calendarLowerBound == X.tomorrow }
        await viewModel.saveChosenDay()

        XCTAssertEqual(viewModel.inlineMessage, "Pick today or a later date.")
        XCTAssertEqual(fake.extendCalls, [])
        XCTAssertEqual(viewModel.chosenDay, X.today)
        XCTAssertEqual(viewModel.kind, .soft)
        XCTAssertEqual(display(viewModel)?.calendarLowerBound, X.tomorrow)
    }

    func test_EX_AC10_interactorRejectsAPastDate_showsPickTodayOrLater_noAlert() async {
        // Given the interactor throws ExtendError.dateInPast (the day turned past in the same moment);
        // When a chosen day is saved; Then the inline message shows and no alert.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }
        fake.errors = [ExtendError.dateInPast]

        viewModel.chooseDay(X.today)
        await viewModel.saveChosenDay()

        XCTAssertEqual(viewModel.inlineMessage, "Pick today or a later date.")
        XCTAssertNil(viewModel.alert)
        XCTAssertEqual(viewModel.chosenDay, X.today)
    }

    // MARK: Someday (AC-26)

    func test_EX_AC26_selectSomeday_saveAsSomeday_extendsWithSomeday() async {
        // When Someday is selected (nothing called) and "Save as Someday" tapped;
        // Then extend is called once with .someday.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        viewModel.selectKind(.someday)
        XCTAssertEqual(fake.extendCalls, [])

        await viewModel.saveAsSomeday()

        XCTAssertEqual(fake.extendCalls, [.init(taskID: X.submitExpenses.id, request: .someday)])
    }

    // MARK: Errors (AC-20)

    func test_EX_AC20_chosenDateFails_dateStillSelectedAlert_selectionKept_retrySendsTheSameRequest() async {
        // Given the write fails once; When Soft Fri 18 Jan is saved;
        // Then O-5 "Your date is still selected. Try again." shows, the day and type stay;
        // When "Try Again" is tapped; Then the same request is sent again.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }
        fake.errors = [PersistenceError.saveFailed]
        viewModel.selectKind(.soft)
        viewModel.chooseDay(X.fri18Jan)

        await viewModel.saveChosenDay()

        XCTAssertEqual(viewModel.alert, dateStillSelected)
        XCTAssertEqual(viewModel.chosenDay, X.fri18Jan)
        XCTAssertEqual(viewModel.kind, .soft)
        XCTAssertNotEqual(viewModel.state, .finished)

        await viewModel.retry()

        let request = ExtendRequest.dated(.soft, .chosen(X.fri18Jan))
        XCTAssertEqual(fake.extendCalls, [.init(taskID: X.submitExpenses.id, request: request),
                                          .init(taskID: X.submitExpenses.id, request: request)])
        XCTAssertNil(viewModel.alert)
    }

    func test_EX_AC20_quickOptionFails_nothingChangedAlert_typeKept_retryRepeats() async {
        // Given the write fails once; When "+1 week" is tapped with Soft selected;
        // Then O-5 "Nothing was changed. Try again." shows and Soft stays; "Try Again" repeats the request.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }
        fake.errors = [PersistenceError.saveFailed]
        viewModel.selectKind(.soft)

        await viewModel.extendByOneWeek()

        XCTAssertEqual(viewModel.alert, nothingChanged)
        XCTAssertEqual(viewModel.kind, .soft)

        await viewModel.retry()

        XCTAssertEqual(fake.extendCalls.map(\.request), [.dated(.soft, .plusOneWeek), .dated(.soft, .plusOneWeek)])
    }

    func test_EX_AC20_somedayFails_nothingChangedAlert() async {
        // Given the write fails; When "Save as Someday" is tapped; Then "Nothing was changed. Try again.".
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }
        fake.errors = [PersistenceError.saveFailed]
        viewModel.selectKind(.someday)

        await viewModel.saveAsSomeday()

        XCTAssertEqual(viewModel.alert, nothingChanged)
        XCTAssertEqual(viewModel.kind, .someday)
    }

    func test_EX_notExpiredOrTaskNotFound_isSilent() async {
        // Given the task left Expired elsewhere (notExpired) or is gone (taskNotFound);
        // When "+1 day" is tapped; Then neither an alert nor an inline message shows.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }
        fake.errors = [ExtendError.notExpired, TaskActionError.taskNotFound]

        await viewModel.extendByOneDay()
        await viewModel.extendByOneDay()

        XCTAssertNil(viewModel.alert)
        XCTAssertNil(viewModel.inlineMessage)
    }

    // MARK: Finishing (EX TSD 8.4)

    func test_EX_AC9_nilSnapshot_finished() async {
        // Given S-11 is ready; When a nil snapshot arrives (extended, or gone); Then the state is .finished.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        fake.send(nil)

        _ = await waitUntil { viewModel.state == .finished }
        XCTAssertEqual(viewModel.state, .finished)
    }

    func test_EX_cancel_callsNothing() async {
        // When Cancel is tapped; Then nothing is extended.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        viewModel.cancel()

        XCTAssertEqual(fake.extendCalls, [])
    }

    // MARK: Pushed inside S-12 (AC-49)

    func test_EX_AC49_pushed_beforeApplyRunsFirst_thenTheExtension() async {
        // Given S-11 pushed inside S-12 with a recording beforeApply;
        // When "+1 week" is tapped; Then beforeApply runs, then extend.
        let events = ExtendEventLog()
        let host = ExtendHost(presentation: .pushed, beforeApply: { events.append("beforeApply") }, finish: {})
        let (viewModel, fake, loading) = await makeLoaded(host: host, events: events)
        defer { loading.cancel() }

        await viewModel.extendByOneWeek()

        XCTAssertEqual(events.entries, ["beforeApply", "extend"])
        XCTAssertEqual(fake.extendCalls.map(\.request), [.dated(.firm, .plusOneWeek)])
    }

    func test_EX_AC49_pushed_beforeApplyThrows_returnsToEditor_noExtension_choiceKept() async {
        // Given S-11 pushed inside S-12 whose save before the action fails;
        // When Soft Fri 18 Jan is saved;
        // Then extend is not called, returnToEditor is set, and the type and day stay selected.
        let host = ExtendHost(presentation: .pushed, beforeApply: { throw BeforeApplyFailure() }, finish: {})
        let (viewModel, fake, loading) = await makeLoaded(host: host)
        defer { loading.cancel() }
        viewModel.selectKind(.soft)
        viewModel.chooseDay(X.fri18Jan)

        await viewModel.saveChosenDay()

        XCTAssertEqual(fake.extendCalls, [])
        XCTAssertTrue(viewModel.returnToEditor)
        XCTAssertEqual(viewModel.kind, .soft)
        XCTAssertEqual(viewModel.chosenDay, X.fri18Jan)
        XCTAssertNil(viewModel.alert)
    }

    func test_EX_DX2_pushed_hasNoTaskLine_sheetNamesTheTask() async {
        // Given S-11 as a sheet and as pushed; Then the sheet names the task and offers Cancel; pushed does neither.
        let (sheet, _, sheetLoading) = await makeLoaded()
        defer { sheetLoading.cancel() }
        let (pushed, _, pushedLoading) = await makeLoaded(host: ExtendHost(presentation: .pushed, beforeApply: nil, finish: {}))
        defer { pushedLoading.cancel() }

        XCTAssertNotNil(display(sheet)?.taskLine)
        XCTAssertEqual(display(sheet)?.showsCancel, true)
        XCTAssertNil(display(pushed)?.taskLine)
        XCTAssertEqual(display(pushed)?.showsCancel, false)
    }
}
