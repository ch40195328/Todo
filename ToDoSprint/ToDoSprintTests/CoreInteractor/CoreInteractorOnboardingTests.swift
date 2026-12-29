import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+Onboarding with fake Managers (PATTERNS 10). Today comes from FakeDayManager.
@MainActor
final class CoreInteractorOnboardingTests: XCTestCase {

    private func makeInteractor(today: CalendarDay, schedule: SprintSchedule? = nil)
        -> (CoreInteractor, FakeSprintManager, FakeDayManager) {
        let sprintManager = FakeSprintManager(schedule: schedule)
        let dayManager = FakeDayManager(today: today)
        return (CoreInteractor(sprintManager: sprintManager, dayManager: dayManager), sprintManager, dayManager)
    }

    func test_SP_AC1_onboardingUpdates_fourOptionsForToday() async {
        // Given today is Sun 30 Dec 2029 and no schedule exists;
        // When onboarding subscribes;
        // Then the first snapshot has today and four options, 1 to 4 weeks, each with the last day of a sprint starting today.
        let (interactor, _, _) = makeInteractor(today: Fixtures.sprintOneStart)
        let recorder = StreamRecorder(interactor.onboardingUpdates())
        defer { recorder.cancel() }

        let snapshots = await recorder.waitForValues(1)

        XCTAssertEqual(snapshots.first, OnboardingSnapshot(today: Fixtures.sprintOneStart, options: Fixtures.optionsForSprintOneStart()))
    }

    func test_SP_AC1_onboardingUpdates_optionsFollowTodayFromDayManager() async {
        // Given today is Thu 3 Jan 2030; When onboarding subscribes;
        // Then the last days are Wed 9, Wed 16, Wed 23 and Wed 30 Jan.
        let today = Fixtures.day(2030, 1, 3)
        let (interactor, _, _) = makeInteractor(today: today)
        let recorder = StreamRecorder(interactor.onboardingUpdates())
        defer { recorder.cancel() }

        let snapshots = await recorder.waitForValues(1)

        XCTAssertEqual(snapshots.first?.today, today)
        XCTAssertEqual(snapshots.first?.options.map(\.length.weeks), [1, 2, 3, 4])
        XCTAssertEqual(snapshots.first?.options.map(\.lastDay), [
            Fixtures.day(2030, 1, 9), Fixtures.day(2030, 1, 16), Fixtures.day(2030, 1, 23), Fixtures.day(2030, 1, 30),
        ])
    }

    func test_SP_AC2_acceptingDefaultStartsTwoWeekSprint() async throws {
        // Given today is Sun 30 Dec 2029 and no schedule;
        // When the user starts the first sprint with the preselected 2 weeks;
        // Then one schedule is written: sprint 1 starts today, ends Sat 12 Jan, next length 2 weeks; its sprint is returned.
        let (interactor, sprintManager, _) = makeInteractor(today: Fixtures.sprintOneStart)

        let sprint = try await interactor.startFirstSprint(length: .default)

        XCTAssertEqual(sprintManager.startFirstSprintCalls, [Fixtures.firstScheduleTwoWeeks()])
        XCTAssertEqual(sprintManager.storedSchedule, Fixtures.firstScheduleTwoWeeks())
        XCTAssertEqual(sprint, Fixtures.twoWeekSprintOne())
    }

    func test_SP_AC3_otherLengthStartsSprintOfThatLengthToday() async throws {
        // Given today is Thu 3 Jan 2030 (any weekday) and no schedule;
        // When the user picks 3 weeks and starts;
        // Then sprint 1 starts Thu 3 Jan, ends Wed 23 Jan, and the next length is 3 weeks.
        let today = Fixtures.day(2030, 1, 3)
        let (interactor, sprintManager, _) = makeInteractor(today: today)
        let threeWeeks = Fixtures.weeks(3)
        let expectedSprint = Sprint(start: today, length: threeWeeks,
                                    lastDay: Fixtures.day(2030, 1, 23), nextSprintStart: Fixtures.day(2030, 1, 24))

        let sprint = try await interactor.startFirstSprint(length: threeWeeks)

        XCTAssertEqual(sprint, expectedSprint)
        XCTAssertEqual(sprintManager.startFirstSprintCalls, [
            SprintSchedule(firstSprintStart: today, currentSprint: expectedSprint, nextLength: threeWeeks,
                           previousSprintStart: nil, evaluatedThrough: today),
        ])
    }

    func test_SP_AC3_oneAndFourWeeks_lastDays() async throws {
        let rows: [(weeks: Int, lastDay: CalendarDay)] = [(1, Fixtures.day(2030, 1, 5)), (4, Fixtures.day(2030, 1, 26))]
        for row in rows {
            // Given today Sun 30 Dec 2029; When starting with 1 or 4 weeks; Then the last day is Sat 5 Jan or Sat 26 Jan.
            let (interactor, _, _) = makeInteractor(today: Fixtures.sprintOneStart)
            let sprint = try await interactor.startFirstSprint(length: Fixtures.weeks(row.weeks))
            XCTAssertEqual(sprint.start, Fixtures.sprintOneStart, "weeks \(row.weeks)")
            XCTAssertEqual(sprint.length.weeks, row.weeks)
            XCTAssertEqual(sprint.lastDay, row.lastDay, "weeks \(row.weeks)")
        }
    }

    func test_SP_AC2_startFirstSprint_usesTodayAtTheTimeOfTheTap() async throws {
        // Given onboarding opened on Sun 30 Dec and the day changed to Mon 31 Dec before the tap;
        // When the user starts; Then sprint 1 starts Mon 31 Dec (SP 3.1: the day onboarding finishes).
        let (interactor, sprintManager, dayManager) = makeInteractor(today: Fixtures.sprintOneStart)
        dayManager.setToday(Fixtures.day(2029, 12, 31))

        let sprint = try await interactor.startFirstSprint(length: .default)

        XCTAssertEqual(sprint.start, Fixtures.day(2029, 12, 31))
        XCTAssertEqual(sprint.lastDay, Fixtures.day(2030, 1, 13))
        XCTAssertEqual(sprintManager.startFirstSprintCalls.first?.firstSprintStart, Fixtures.day(2029, 12, 31))
    }

    func test_SP_AC2_startFirstSprint_saveFailure_throwsPersistenceError() async {
        // Given the store cannot save; When starting the first sprint; Then PersistenceError.saveFailed is thrown and nothing is stored.
        let (interactor, sprintManager, _) = makeInteractor(today: Fixtures.sprintOneStart)
        sprintManager.failStartFirstSprint(with: .saveFailed)

        do {
            _ = try await interactor.startFirstSprint(length: .default)
            XCTFail("expected PersistenceError.saveFailed")
        } catch {
            XCTAssertEqual(error as? PersistenceError, .saveFailed)
        }
        XCTAssertNil(sprintManager.storedSchedule)
    }

    func test_SP_AC46_startFirstSprint_writesOnlyTheSchedule() async throws {
        // Given no schedule; When the first sprint starts;
        // Then exactly one write happens (the schedule), nothing else is created by this call.
        let (interactor, sprintManager, _) = makeInteractor(today: Fixtures.sprintOneStart)

        _ = try await interactor.startFirstSprint(length: .default)

        XCTAssertEqual(sprintManager.startFirstSprintCalls.count, 1)
    }
}
