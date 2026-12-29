import Foundation
import XCTest
@testable import ToDoSprint

/// OnboardingViewModel (S-01, SP TSD 8.2) with FakeOnboardingInteractor. Copy from SP UX 2.
@MainActor
final class OnboardingViewModelTests: XCTestCase {

    private let snapshotSprintOneStart = OnboardingSnapshot(today: Fixtures.sprintOneStart,
                                                            options: Fixtures.optionsForSprintOneStart())

    private func makeLoaded(
        startResult: Result<Sprint, PersistenceError> = .success(Fixtures.twoWeekSprintOne())
    ) async -> (OnboardingViewModel, FakeOnboardingInteractor, _Concurrency.Task<Void, Never>) {
        let fake = FakeOnboardingInteractor(snapshot: snapshotSprintOneStart, startFirstSprintResult: startResult)
        let viewModel = OnboardingViewModel(interactor: fake)
        let loading = _Concurrency.Task { await viewModel.load() }
        let loaded = await waitUntil { viewModel.rows.count == 4 }
        XCTAssertTrue(loaded, "rows never loaded")
        return (viewModel, fake, loading)
    }

    private let expectedTitles = [
        "1 week · last day Sat 5 Jan",
        "2 weeks · last day Sat 12 Jan",
        "3 weeks · last day Sat 19 Jan",
        "4 weeks · last day Sat 26 Jan",
    ]

    private let expectedAccessibilityLabels = [
        "1 week, last day Saturday 5 January",
        "2 weeks, last day Saturday 12 January",
        "3 weeks, last day Saturday 19 January",
        "4 weeks, last day Saturday 26 January",
    ]

    // MARK: Rows and default (AC-1)

    func test_SP_AC1_rows_fourLengthsWithLastDayTitles() async {
        // Given today is Sun 30 Dec 2029; When onboarding loads;
        // Then four rows, 1 to 4 weeks, titled "<n> week(s) · last day <Sat 5 Jan>".
        let (viewModel, _, loading) = await makeLoaded()
        defer { loading.cancel() }

        XCTAssertEqual(viewModel.rows.map(\.length.weeks), [1, 2, 3, 4])
        XCTAssertEqual(viewModel.rows.map(\.title), expectedTitles)
        XCTAssertEqual(viewModel.rows.map(\.id), [1, 2, 3, 4])
    }

    func test_SP_AC1_rows_accessibilityLabels_longDates() async {
        // Given the same rows; Then VoiceOver labels use the long date: "2 weeks, last day Saturday 12 January".
        let (viewModel, _, loading) = await makeLoaded()
        defer { loading.cancel() }

        XCTAssertEqual(viewModel.rows.map(\.accessibilityLabel), expectedAccessibilityLabels)
    }

    func test_SP_AC1_default_twoWeeksPreselected() async {
        // Given onboarding opens; Then 2 weeks is selected and it is the only checked row.
        let (viewModel, _, loading) = await makeLoaded()
        defer { loading.cancel() }

        XCTAssertEqual(viewModel.selected, .default)
        XCTAssertEqual(viewModel.selected.weeks, 2)
        XCTAssertEqual(viewModel.rows.map(\.isSelected), [false, true, false, false])
    }

    func test_SP_AC1_beforeLoad_selectionIsDefault_noAlert_notStarting() {
        // Given a new ViewModel; Then 2 weeks is selected, no alert, not starting, no rows yet.
        let fake = FakeOnboardingInteractor(snapshot: nil, startFirstSprintResult: .success(Fixtures.twoWeekSprintOne()))
        let viewModel = OnboardingViewModel(interactor: fake)

        XCTAssertEqual(viewModel.selected, .default)
        XCTAssertNil(viewModel.alert)
        XCTAssertFalse(viewModel.isStarting)
        XCTAssertTrue(viewModel.rows.isEmpty)
    }

    // MARK: Selection (AC-3)

    func test_SP_AC3_select_movesCheckmarkOnly_nothingSaved() async {
        // Given onboarding with 2 weeks checked; When the user taps the 3 weeks row;
        // Then 3 weeks is the only checked row and nothing is started or saved.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        viewModel.select(Fixtures.weeks(3))

        XCTAssertEqual(viewModel.selected, Fixtures.weeks(3))
        XCTAssertEqual(viewModel.rows.map(\.isSelected), [false, false, true, false])
        XCTAssertEqual(viewModel.rows.map(\.title), expectedTitles)
        XCTAssertTrue(fake.startFirstSprintCalls.isEmpty)
        XCTAssertFalse(viewModel.isStarting)
    }

    func test_SP_AC3_select_exactlyOneRowCheckedAfterEachTap() async {
        let (viewModel, _, loading) = await makeLoaded()
        defer { loading.cancel() }

        for weeks in [1, 4, 2, 3, 3] {
            // Given any row tap; Then exactly that one row is checked.
            viewModel.select(Fixtures.weeks(weeks))
            XCTAssertEqual(viewModel.rows.filter(\.isSelected).map(\.length.weeks), [weeks])
        }
    }

    // MARK: Start (AC-2, AC-3)

    func test_SP_AC2_start_withDefault_startsTwoWeeks() async {
        // Given 2 weeks is preselected; When the user taps "Start my first sprint" (one tap);
        // Then the interactor starts the first sprint with 2 weeks, no alert.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        await viewModel.start()

        XCTAssertEqual(fake.startFirstSprintCalls, [.default])
        XCTAssertNil(viewModel.alert)
        XCTAssertFalse(viewModel.isStarting)
    }

    func test_SP_AC3_start_withSelectedLength_startsThatLength() async {
        // Given the user selected 4 weeks; When they start; Then the interactor is called with 4 weeks.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }

        viewModel.select(Fixtures.weeks(4))
        await viewModel.start()

        XCTAssertEqual(fake.startFirstSprintCalls, [Fixtures.weeks(4)])
    }

    func test_SP_AC2_start_isStartingWhileTheCallRuns() async {
        // Given the start call has not returned yet; Then isStarting is true; When it returns; Then false.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }
        fake.holdsStartFirstSprint = true

        let starting = _Concurrency.Task { await viewModel.start() }
        let called = await waitUntil { fake.startFirstSprintCalls.count == 1 }
        XCTAssertTrue(called)
        XCTAssertTrue(viewModel.isStarting)

        fake.releaseStartFirstSprint()
        await starting.value
        XCTAssertFalse(viewModel.isStarting)
    }

    // MARK: Save error (S-01 save error state)

    func test_SP_AC3_startFailure_showsAlert_keepsSelection() async {
        // Given the user selected 3 weeks and saving fails;
        // When they tap "Start my first sprint";
        // Then the alert "Couldn't start your sprint" / "Your choice is still selected. Try again." shows and 3 weeks stays checked.
        let (viewModel, fake, loading) = await makeLoaded(startResult: .failure(.saveFailed))
        defer { loading.cancel() }
        viewModel.select(Fixtures.weeks(3))

        await viewModel.start()

        XCTAssertEqual(viewModel.alert, SaveErrorAlert(title: "Couldn't start your sprint",
                                                       message: "Your choice is still selected. Try again."))
        XCTAssertEqual(viewModel.selected, Fixtures.weeks(3))
        XCTAssertEqual(viewModel.rows.map(\.isSelected), [false, false, true, false])
        XCTAssertFalse(viewModel.isStarting)
        XCTAssertEqual(fake.startFirstSprintCalls, [Fixtures.weeks(3)])
    }

    func test_SP_AC3_startFailure_tryAgain_retriesWithSameLength() async {
        // Given a failed start with 3 weeks; When the user chooses "Try Again" (start again) and it succeeds;
        // Then the second call uses 3 weeks too.
        let (viewModel, fake, loading) = await makeLoaded(startResult: .failure(.saveFailed))
        defer { loading.cancel() }
        viewModel.select(Fixtures.weeks(3))
        await viewModel.start()

        fake.startFirstSprintResult = .success(Fixtures.twoWeekSprintOne())
        await viewModel.start()

        XCTAssertEqual(fake.startFirstSprintCalls, [Fixtures.weeks(3), Fixtures.weeks(3)])
    }

    // MARK: Resume (AC-4) and day change

    func test_SP_AC4_newViewModel_neverAssumesEarlierChoice() async {
        // Given a previous onboarding screen had 4 weeks checked but never confirmed;
        // When the app is reopened (a new ViewModel);
        // Then 2 weeks is checked again and nothing was started.
        let (first, fake, firstLoading) = await makeLoaded()
        first.select(Fixtures.weeks(4))
        firstLoading.cancel()

        let reopened = OnboardingViewModel(interactor: fake)
        let loading = _Concurrency.Task { await reopened.load() }
        defer { loading.cancel() }
        _ = await waitUntil { reopened.rows.count == 4 }

        XCTAssertEqual(reopened.selected, .default)
        XCTAssertEqual(reopened.rows.map(\.isSelected), [false, true, false, false])
        XCTAssertTrue(fake.startFirstSprintCalls.isEmpty)
    }

    func test_SP_AC1_dayChange_recomputesRows_keepsSelection() async {
        // Given onboarding open on Sun 30 Dec with 3 weeks checked;
        // When the day changes to Mon 31 Dec;
        // Then the row dates recompute from the new today and 3 weeks stays checked.
        let (viewModel, fake, loading) = await makeLoaded()
        defer { loading.cancel() }
        viewModel.select(Fixtures.weeks(3))

        fake.send(OnboardingSnapshot(today: Fixtures.day(2029, 12, 31), options: [
            SprintLengthOption(length: Fixtures.weeks(1), lastDay: Fixtures.day(2030, 1, 6)),
            SprintLengthOption(length: Fixtures.weeks(2), lastDay: Fixtures.day(2030, 1, 13)),
            SprintLengthOption(length: Fixtures.weeks(3), lastDay: Fixtures.day(2030, 1, 20)),
            SprintLengthOption(length: Fixtures.weeks(4), lastDay: Fixtures.day(2030, 1, 27)),
        ]))
        let updated = await waitUntil { viewModel.rows.first?.title == "1 week · last day Sun 6 Jan" }

        XCTAssertTrue(updated)
        XCTAssertEqual(viewModel.rows.map(\.title), [
            "1 week · last day Sun 6 Jan",
            "2 weeks · last day Sun 13 Jan",
            "3 weeks · last day Sun 20 Jan",
            "4 weeks · last day Sun 27 Jan",
        ])
        XCTAssertEqual(viewModel.rows.first(where: { $0.length.weeks == 2 })?.accessibilityLabel,
                       "2 weeks, last day Sunday 13 January")
        XCTAssertEqual(viewModel.selected, Fixtures.weeks(3))
        XCTAssertEqual(viewModel.rows.map(\.isSelected), [false, false, true, false])
    }
}
