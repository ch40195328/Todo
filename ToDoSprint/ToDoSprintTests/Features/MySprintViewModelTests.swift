import Foundation
import XCTest
@testable import ToDoSprint

/// MySprintViewModel (S-02, SP TSD 8.3, iteration 0: header and full-empty state) with FakeMySprintInteractor.
@MainActor
final class MySprintViewModelTests: XCTestCase {

    private let emptyState = EmptyStateDisplay(title: "Nothing in this sprint yet",
                                               message: "Add the tasks you're committing to for this sprint.")

    private func snapshot(today: CalendarDay, dayNumber: Int, sprint: Sprint = Fixtures.twoWeekSprintOne()) -> MySprintSnapshot {
        MySprintSnapshot(today: today, sprint: sprint,
                         position: SprintPosition(dayNumber: dayNumber, lengthInDays: sprint.length.days, lastDay: sprint.lastDay))
    }

    private func loadedDisplay(for snapshot: MySprintSnapshot) async -> MySprintViewModel.State {
        let fake = FakeMySprintInteractor(snapshot: snapshot)
        let viewModel = MySprintViewModel(interactor: fake, locale: Fixtures.gbLocale)
        let loading = _Concurrency.Task { await viewModel.load() }
        defer { loading.cancel() }
        _ = await waitUntil { viewModel.state != .loading }
        return viewModel.state
    }

    func test_SP_AC5_loading_thenLoaded() async {
        // Given no snapshot has arrived; Then the state is .loading;
        // When the first snapshot arrives; Then the state is .loaded.
        let fake = FakeMySprintInteractor(snapshot: nil)
        let viewModel = MySprintViewModel(interactor: fake, locale: Fixtures.gbLocale)
        XCTAssertEqual(viewModel.state, .loading)

        let loading = _Concurrency.Task { await viewModel.load() }
        defer { loading.cancel() }
        _ = await waitUntil(timeout: .milliseconds(100)) { viewModel.state != .loading }
        XCTAssertEqual(viewModel.state, .loading, "must stay loading until a snapshot arrives")

        fake.send(snapshot(today: Fixtures.day(2030, 1, 3), dayNumber: 5))
        let loaded = await waitUntil { viewModel.state != .loading }
        XCTAssertTrue(loaded)
    }

    func test_SP_AC5_header_dayFiveOfFourteen_lastDaySat12Jan() async {
        // Given today is Thu 3 Jan in sprint 1 (Sun 30 Dec to Sat 12 Jan);
        // When My Sprint shows; Then the header reads "Day 5 of 14, last day Sat 12 Jan"
        // and VoiceOver reads "Day 5 of 14, last day Saturday 12 January".
        let state = await loadedDisplay(for: snapshot(today: Fixtures.day(2030, 1, 3), dayNumber: 5))

        XCTAssertEqual(state, .loaded(MySprintDisplay(
            header: HeaderDisplay(positionText: "Day 5 of 14, last day Sat 12 Jan",
                                  accessibilityLabel: "Day 5 of 14, last day Saturday 12 January"),
            emptyState: emptyState
        )))
    }

    func test_SP_AC45_header_lastDay_dayFourteenOfFourteen() async {
        // Given today is the last day Sat 12 Jan; Then "Day 14 of 14, last day Sat 12 Jan".
        let state = await loadedDisplay(for: snapshot(today: Fixtures.sprintOneLastDay, dayNumber: 14))

        guard case .loaded(let display) = state else { return XCTFail("not loaded: \(state)") }
        XCTAssertEqual(display.header.positionText, "Day 14 of 14, last day Sat 12 Jan")
        XCTAssertEqual(display.header.accessibilityLabel, "Day 14 of 14, last day Saturday 12 January")
    }

    func test_SP_AC46_header_firstDayAfterOnboarding_dayOneOfFourteen() async {
        // Given onboarding just finished today Sun 30 Dec with 2 weeks; Then "Day 1 of 14, last day Sat 12 Jan".
        let state = await loadedDisplay(for: snapshot(today: Fixtures.sprintOneStart, dayNumber: 1))

        guard case .loaded(let display) = state else { return XCTFail("not loaded: \(state)") }
        XCTAssertEqual(display.header.positionText, "Day 1 of 14, last day Sat 12 Jan")
    }

    func test_SP_AC5_header_oneWeekSprint_usesItsLengthAndLastDay() async {
        // Given a 1-week sprint Sun 30 Dec to Sat 5 Jan on day 3; Then "Day 3 of 7, last day Sat 5 Jan".
        let oneWeek = Sprint(start: Fixtures.sprintOneStart, length: Fixtures.weeks(1),
                             lastDay: Fixtures.day(2030, 1, 5), nextSprintStart: Fixtures.day(2030, 1, 6))
        let state = await loadedDisplay(for: snapshot(today: Fixtures.day(2030, 1, 1), dayNumber: 3, sprint: oneWeek))

        guard case .loaded(let display) = state else { return XCTFail("not loaded: \(state)") }
        XCTAssertEqual(display.header.positionText, "Day 3 of 7, last day Sat 5 Jan")
        XCTAssertEqual(display.header.accessibilityLabel, "Day 3 of 7, last day Saturday 5 January")
    }

    func test_SP_AC18_emptySprint_showsEmptyStateCopy() async {
        // Given the active sprint has no tasks; When My Sprint shows;
        // Then the empty state reads "Nothing in this sprint yet" / "Add the tasks you're committing to for this sprint.".
        let state = await loadedDisplay(for: snapshot(today: Fixtures.sprintOneStart, dayNumber: 1))

        guard case .loaded(let display) = state else { return XCTFail("not loaded: \(state)") }
        XCTAssertEqual(display.emptyState.title, "Nothing in this sprint yet")
        XCTAssertEqual(display.emptyState.message, "Add the tasks you're committing to for this sprint.")
    }

    func test_SP_AC5_header_followsNewSnapshots() async {
        // Given My Sprint shows Day 5; When a new snapshot for Fri 4 Jan arrives (midnight);
        // Then the header reads "Day 6 of 14, last day Sat 12 Jan".
        let fake = FakeMySprintInteractor(snapshot: snapshot(today: Fixtures.day(2030, 1, 3), dayNumber: 5))
        let viewModel = MySprintViewModel(interactor: fake, locale: Fixtures.gbLocale)
        let loading = _Concurrency.Task { await viewModel.load() }
        defer { loading.cancel() }
        _ = await waitUntil { viewModel.state != .loading }

        fake.send(snapshot(today: Fixtures.day(2030, 1, 4), dayNumber: 6))
        let expected = MySprintViewModel.State.loaded(MySprintDisplay(
            header: HeaderDisplay(positionText: "Day 6 of 14, last day Sat 12 Jan",
                                  accessibilityLabel: "Day 6 of 14, last day Saturday 12 January"),
            emptyState: emptyState
        ))
        let updated = await waitUntil { viewModel.state == expected }

        XCTAssertTrue(updated, "state is \(viewModel.state)")
    }

    // MARK: Copy (SP UX 3.1, 3.6)

    func test_SP_AC18_titleAndEmptyStateSymbol() {
        // Given My Sprint; Then the large title is "My Sprint" and the full-empty state uses the `checklist` symbol.
        let viewModel = MySprintViewModel(interactor: FakeMySprintInteractor(snapshot: nil), locale: Fixtures.gbLocale)

        XCTAssertEqual(viewModel.title, "My Sprint")
        XCTAssertEqual(viewModel.emptyStateSymbol, "checklist")
    }

    // MARK: Locale (APP-FLOW: "Dates use the device locale's format")

    func test_SP_AC5_header_otherLocale_dateFollowsTheLocale() async {
        // Given today is Thu 3 Jan in sprint 1 and the device locale is en_US;
        // When My Sprint shows;
        // Then the header still starts "Day 5 of 14, last day " and shows the day number 12,
        // but the date is not the en_GB form "Sat 12 Jan". Exact US strings are left to the system.
        let fake = FakeMySprintInteractor(snapshot: snapshot(today: Fixtures.day(2030, 1, 3), dayNumber: 5))
        let viewModel = MySprintViewModel(interactor: fake, locale: Locale(identifier: "en_US"))
        let loading = _Concurrency.Task { await viewModel.load() }
        defer { loading.cancel() }
        _ = await waitUntil { viewModel.state != .loading }

        guard case .loaded(let display) = viewModel.state else { return XCTFail("not loaded: \(viewModel.state)") }
        let prefix = "Day 5 of 14, last day "
        XCTAssertTrue(display.header.positionText.hasPrefix(prefix), display.header.positionText)
        XCTAssertNotEqual(display.header.positionText, "Day 5 of 14, last day Sat 12 Jan")
        XCTAssertTrue(display.header.positionText.dropFirst(prefix.count).contains("12"), display.header.positionText)
        XCTAssertTrue(display.header.accessibilityLabel.hasPrefix(prefix), display.header.accessibilityLabel)
        XCTAssertNotEqual(display.header.accessibilityLabel, "Day 5 of 14, last day Saturday 12 January")
        XCTAssertTrue(display.header.accessibilityLabel.contains("12"), display.header.accessibilityLabel)
    }
}
