import Foundation
import XCTest
@testable import ToDoSprint

/// Open screens follow the day (SP AC-55, AC-54, AC-42, AC-41 header part; SP TSD 5.3 "every snapshot
/// stream also merges dayUpdates()"). CoreInteractor over Track1Graph, the day moved by hand through
/// FakeDayManagerWithUpdates; the ViewModel tests use the real CoreInteractor with en_GB passed explicitly.
/// No rollover in iteration 1: every day here stays inside sprint 1 (Sun 30 Dec 2029 to Sat 12 Jan 2030).
@MainActor
final class DayChangeScreensTests: XCTestCase {

    private var tasks: [_Concurrency.Task<Void, Never>] = []

    override func tearDown() async throws {
        for task in tasks { task.cancel() }
        tasks = []
        try await super.tearDown()
    }

    private func run(_ body: @escaping @MainActor () async -> Void) {
        tasks.append(_Concurrency.Task { await body() })
    }

    private func options(today: CalendarDay, lastDays: [CalendarDay]) -> OnboardingSnapshot {
        OnboardingSnapshot(today: today, options: zip(1...4, lastDays).map {
            SprintLengthOption(length: Track1.weeks($0.0), lastDay: $0.1)
        })
    }

    // MARK: Onboarding snapshot (CoreInteractor+Onboarding)

    func test_SP_AC55_onboardingUpdates_midnight_reEmitsOptionsForTheNewDay() async {
        // Given onboarding is open on Sun 30 Dec 2029 (no schedule yet);
        let graph = Track1Graph(schedule: nil, today: Track1.day(2029, 12, 30), now: Track1.utc(2029, 12, 30, 23, 0))
        let recorder = Track1StreamRecorder(graph.interactor.onboardingUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        // When local midnight passes to Mon 31 Dec;
        graph.dayManager.moveTo(Track1.day(2029, 12, 31), now: Track1.utc(2029, 12, 31, 0, 0, 1))

        // Then a second snapshot has options counted from Mon 31 Dec.
        let values = await recorder.waitForValues(2)
        XCTAssertEqual(values, [
            options(today: Track1.day(2029, 12, 30), lastDays: [
                Track1.day(2030, 1, 5), Track1.day(2030, 1, 12), Track1.day(2030, 1, 19), Track1.day(2030, 1, 26),
            ]),
            options(today: Track1.day(2029, 12, 31), lastDays: [
                Track1.day(2030, 1, 6), Track1.day(2030, 1, 13), Track1.day(2030, 1, 20), Track1.day(2030, 1, 27),
            ]),
        ])
    }

    // MARK: My Sprint snapshot (CoreInteractor+MySprint)

    func test_SP_AC55_mySprintUpdates_midnight_newPosition_noWrite() async {
        // Given My Sprint is open on Thu 3 Jan 2030, day 5 of sprint 1;
        let graph = Track1Graph()
        let recorder = Track1StreamRecorder(graph.interactor.mySprintUpdates())
        defer { recorder.cancel() }
        let first = await recorder.waitForValues(1)
        XCTAssertEqual(first.first?.position.dayNumber, 5)

        // When local midnight passes to Fri 4 Jan, with no data written;
        graph.dayManager.moveTo(Track1.day(2030, 1, 4), now: Track1.utc(2030, 1, 4, 0, 0, 1))

        // Then a new snapshot shows today Fri 4 Jan, day 6 of 14, same sprint; nothing was written.
        let values = await recorder.waitForValues(2)
        XCTAssertEqual(values.count, 2)
        XCTAssertEqual(values.last?.today, Track1.day(2030, 1, 4))
        XCTAssertEqual(values.last?.position, SprintPosition(dayNumber: 6, lengthInDays: 14, lastDay: Track1.day(2030, 1, 12)))
        XCTAssertEqual(values.last?.sprint, Track1.twoWeekSprintOne())
        XCTAssertEqual(graph.bucketManager.writeCalls, [])
    }

    func test_SP_AC54_mySprintUpdates_backFromBackground_severalDaysLater() async {
        // Given My Sprint was open on Thu 3 Jan; When the app returns on Wed 9 Jan (the DayManager emits it);
        let graph = Track1Graph()
        let recorder = Track1StreamRecorder(graph.interactor.mySprintUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)
        graph.dayManager.moveTo(Track1.day(2030, 1, 9), now: Track1.utc(2030, 1, 9, 8, 0))

        // Then the snapshot is day 11 of 14.
        let values = await recorder.waitForValues(2)
        XCTAssertEqual(values.last?.position.dayNumber, 11)
    }

    func test_SP_AC42_mySprintUpdates_clockSetBackBeforeStart_dayOne_sprintUnchanged() async {
        // Given My Sprint is open on Thu 3 Jan 2030 in sprint 1 (starts Sun 30 Dec 2029);
        let graph = Track1Graph()
        let recorder = Track1StreamRecorder(graph.interactor.mySprintUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        // When the clock is set back to Fri 28 Dec 2029;
        graph.dayManager.moveTo(Track1.day(2029, 12, 28), now: Track1.utc(2029, 12, 28, 10, 0))

        // Then the sprint does not move back and the header position reads Day 1 (DECISIONS 2026-12-28).
        let values = await recorder.waitForValues(2)
        XCTAssertEqual(values.last?.sprint, Track1.twoWeekSprintOne())
        XCTAssertEqual(values.last?.position.dayNumber, 1)
    }

    // MARK: ViewModels on the real CoreInteractor (en_GB)

    func test_SP_AC55_onboardingRows_updateAtMidnight_keepSelection() async {
        // Given onboarding is open on Sun 30 Dec 2029 with 3 weeks selected;
        let graph = Track1Graph(schedule: nil, today: Track1.day(2029, 12, 30), now: Track1.utc(2029, 12, 30, 23, 0))
        let viewModel = OnboardingViewModel(interactor: graph.interactor, locale: Track1.gbLocale)
        run { await viewModel.load() }
        let loaded = await track1WaitUntil { viewModel.rows.count == 4 }
        XCTAssertTrue(loaded, "rows never loaded")
        XCTAssertEqual(viewModel.rows.first?.title, "1 week · last day Sat 5 Jan")
        viewModel.select(Track1.weeks(3))

        // When local midnight passes to Mon 31 Dec;
        graph.dayManager.moveTo(Track1.day(2029, 12, 31), now: Track1.utc(2029, 12, 31, 0, 0, 1))

        // Then the rows read from the new day and 3 weeks stays selected.
        let updated = await track1WaitUntil { viewModel.rows.first?.title == "1 week · last day Sun 6 Jan" }
        XCTAssertTrue(updated, "rows are \(viewModel.rows.map(\.title))")
        XCTAssertEqual(viewModel.rows.map(\.title), [
            "1 week · last day Sun 6 Jan",
            "2 weeks · last day Sun 13 Jan",
            "3 weeks · last day Sun 20 Jan",
            "4 weeks · last day Sun 27 Jan",
        ])
        XCTAssertEqual(viewModel.rows.map(\.isSelected), [false, false, true, false])
    }

    func test_SP_AC55_onboarding_startAfterMidnight_startsOnTheNewDay() async throws {
        // Given onboarding opened on Sun 30 Dec 2029 and midnight passed to Mon 31 Dec;
        let graph = Track1Graph(schedule: nil, today: Track1.day(2029, 12, 30), now: Track1.utc(2029, 12, 30, 23, 0))
        graph.dayManager.moveTo(Track1.day(2029, 12, 31), now: Track1.utc(2029, 12, 31, 0, 0, 1))

        // When the user starts a 2-week sprint; Then it starts Mon 31 Dec and ends Sun 13 Jan.
        let sprint = try await graph.interactor.startFirstSprint(length: Track1.weeks(2))
        XCTAssertEqual(sprint.start, Track1.day(2029, 12, 31))
        XCTAssertEqual(sprint.lastDay, Track1.day(2030, 1, 13))
    }

    func test_SP_AC55_AC41_mySprintHeader_updatesAtMidnight() async {
        // Given My Sprint is open on Thu 3 Jan 2030: "Day 5 of 14, last day Sat 12 Jan";
        let graph = Track1Graph()
        let viewModel = MySprintViewModel(interactor: graph.interactor, locale: Track1.gbLocale)
        run { await viewModel.load() }
        let loaded = await track1WaitUntil { viewModel.state != .loading }
        XCTAssertTrue(loaded)
        guard case .loaded(let before) = viewModel.state else { return XCTFail("not loaded") }
        XCTAssertEqual(before.header.positionText, "Day 5 of 14, last day Sat 12 Jan")

        // When local midnight passes to Fri 4 Jan without the user leaving the screen;
        graph.dayManager.moveTo(Track1.day(2030, 1, 4), now: Track1.utc(2030, 1, 4, 0, 0, 1))

        // Then the header reads "Day 6 of 14, last day Sat 12 Jan" (VoiceOver "…Saturday 12 January").
        let updated = await track1WaitUntil {
            guard case .loaded(let display) = viewModel.state else { return false }
            return display.header.positionText == "Day 6 of 14, last day Sat 12 Jan"
        }
        XCTAssertTrue(updated, "state is \(viewModel.state)")
        guard case .loaded(let after) = viewModel.state else { return XCTFail("not loaded") }
        XCTAssertEqual(after.header.accessibilityLabel, "Day 6 of 14, last day Saturday 12 January")
    }

    func test_SP_AC42_mySprintHeader_clockSetBack_readsDayOne() async {
        // Given My Sprint is open on Thu 3 Jan 2030;
        let graph = Track1Graph()
        let viewModel = MySprintViewModel(interactor: graph.interactor, locale: Track1.gbLocale)
        run { await viewModel.load() }
        _ = await track1WaitUntil { viewModel.state != .loading }

        // When the clock is set back to Fri 28 Dec 2029;
        graph.dayManager.moveTo(Track1.day(2029, 12, 28), now: Track1.utc(2029, 12, 28, 10, 0))

        // Then the header reads "Day 1 of 14, last day Sat 12 Jan".
        let updated = await track1WaitUntil {
            guard case .loaded(let display) = viewModel.state else { return false }
            return display.header.positionText == "Day 1 of 14, last day Sat 12 Jan"
        }
        XCTAssertTrue(updated, "state is \(viewModel.state)")
    }
}
