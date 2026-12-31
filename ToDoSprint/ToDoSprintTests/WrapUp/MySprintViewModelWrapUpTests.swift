import Foundation
import XCTest
@testable import ToDoSprint

/// MySprintViewModel card and More menu entry (SC TSD 9.1, SP TSD 8.3; SC AC-1, AC-14, AC-39, AC-41, AC-44;
/// SP AC-51, AC-58, AC-59, AC-60) with FakeMySprintInteractor. Functional only: style, Not now, what opens.
@MainActor
final class MySprintViewModelWrapUpTests: XCTestCase {
    typealias W = WrapUpFixtures
    typealias F = RolloverFixtures

    private func snapshot(card: WrapUpCard?, planningEntry: PlanningEntry = .planNextSprint,
                          sprint: Sprint = RolloverFixtures.sprint1, today: CalendarDay = WrapUpFixtures.checkDay,
                          dayNumber: Int = 13) -> MySprintSnapshot {
        MySprintSnapshot(
            today: today,
            sprint: sprint,
            position: SprintPosition(dayNumber: dayNumber, lengthInDays: sprint.length.days, lastDay: sprint.lastDay),
            nextSprint: Sprint(start: sprint.nextSprintStart, length: sprint.length),
            thisSprintTasks: [],
            nextSprintTasks: [],
            doneTasks: [],
            effort: .zero,
            nextSprintEffort: .zero,
            hasPullCandidates: false,
            planningEntry: planningEntry,
            wrapUpCard: card
        )
    }

    private let fullWrapCard = WrapUpFixtures.card(title: .wrapUpThisSprint, presentation: .full, unfinished: 3,
                                                   suggestions: 2, startStep: .sprintCheck)
    private let compactWrapCard = WrapUpFixtures.card(title: .wrapUpThisSprint, presentation: .compact, unfinished: 3,
                                                      suggestions: 2, startStep: .sprintCheck)
    private let fullPlanCard = WrapUpFixtures.card(title: .planNextSprint, presentation: .full, unfinished: 0,
                                                   suggestions: 2, startStep: .planning(.planNextSprint))
    private let compactNothingLeft = WrapUpFixtures.card(title: .wrapUpThisSprint, presentation: .compact, unfinished: 0,
                                                         suggestions: 0, startStep: .sprintCheck)

    private func display(_ viewModel: MySprintViewModel) -> MySprintDisplay? {
        guard case .loaded(let display) = viewModel.state else { return nil }
        return display
    }

    private func loaded(_ snapshot: MySprintSnapshot) async -> (MySprintViewModel, FakeMySprintInteractor, BackgroundRun) {
        let fake = FakeMySprintInteractor(snapshot: snapshot)
        let viewModel = MySprintViewModel(interactor: fake, locale: Fixtures.gbLocale)
        let run = BackgroundRun { await viewModel.load() }
        _ = await waitUntil { viewModel.state != .loading }
        return (viewModel, fake, run)
    }

    // MARK: The card (AC-1, AC-14, AC-2)

    func test_SC_AC1_fullCard_shownFull_withNotNow() async {
        // Given the snapshot has a full "Wrap up this sprint" card; Then My Sprint shows it full with "Not now".
        let (viewModel, _, run) = await loaded(snapshot(card: fullWrapCard))
        defer { run.cancel() }

        XCTAssertEqual(display(viewModel)?.card?.style, .full)
        XCTAssertEqual(display(viewModel)?.card?.showsNotNow, true)
    }

    func test_SC_AC14_SP_AC51_compactCard_shownAsCompactRow_withoutNotNow() async {
        // Given the card was dismissed (compact); Then My Sprint still shows it, as a compact row with no "Not now".
        let (viewModel, _, run) = await loaded(snapshot(card: compactWrapCard))
        defer { run.cancel() }

        XCTAssertEqual(display(viewModel)?.card?.style, .compact)
        XCTAssertEqual(display(viewModel)?.card?.showsNotNow, false)
    }

    func test_SC_AC2_AC41_noCard_noCardShown() async {
        // Given the snapshot has no card (before the check day, or after the sprint ended); Then none is shown.
        let (viewModel, _, run) = await loaded(snapshot(card: nil, today: W.day(2030, 1, 3), dayNumber: 5))
        defer { run.cancel() }

        XCTAssertNotNil(display(viewModel))
        XCTAssertNil(display(viewModel)?.card)
    }

    func test_SP_AC58_cardArrivesLater_shownWithoutReload() async {
        // Given My Sprint shows no card; When a snapshot with a full card arrives; Then the card is shown.
        let (viewModel, fake, run) = await loaded(snapshot(card: nil))
        defer { run.cancel() }

        fake.send(snapshot(card: fullPlanCard))

        let shown = await waitUntil { self.display(viewModel)?.card?.style == .full }
        XCTAssertTrue(shown)
    }

    // MARK: Opening the flow (AC-1, AC-39, AC-44)

    func test_SC_AC1_openWrapUp_unfinished_presentsTheFlowOnTheCheck() async {
        // Given a full card with unfinished tasks; When it is tapped; Then S-03 opens for sprint 1 on the check.
        let (viewModel, _, run) = await loaded(snapshot(card: fullWrapCard))
        defer { run.cancel() }

        viewModel.openWrapUp()

        XCTAssertEqual(viewModel.presented, .wrapUp(WrapUpLaunch(sprintStart: F.s1Start, rootStep: .sprintCheck)))
    }

    func test_SC_AC39_openWrapUp_onlySuggestions_presentsPlanningForTheNextSprint() async {
        // Given a "Plan next sprint" card (nothing unfinished); When it is tapped; Then S-03 opens on planning.
        let (viewModel, _, run) = await loaded(snapshot(card: fullPlanCard))
        defer { run.cancel() }

        viewModel.openWrapUp()

        XCTAssertEqual(viewModel.presented,
                       .wrapUp(WrapUpLaunch(sprintStart: F.s1Start, rootStep: .planning(.planNextSprint))))
    }

    func test_SC_AC44_SP_AC59_openCompactNothingLeft_presentsTheCheck() async {
        // Given the compact card with nothing left; When it is tapped; Then S-03 opens on the check
        // (which shows "Nothing left to decide.").
        let (viewModel, _, run) = await loaded(snapshot(card: compactNothingLeft))
        defer { run.cancel() }

        viewModel.openWrapUp()

        XCTAssertEqual(viewModel.presented, .wrapUp(WrapUpLaunch(sprintStart: F.s1Start, rootStep: .sprintCheck)))
    }

    // MARK: Not now (AC-14, AC-41; SP AC-51)

    func test_SC_AC14_notNow_dismissesForItsSprint_thenCompactRow_reopensTheCheck() async {
        // Given a full card; When "Not now" is tapped; Then dismissWrapUpCard(sprint 1) is called;
        // When the compact snapshot follows; Then the card is a compact row and tapping it reopens the check.
        let (viewModel, fake, run) = await loaded(snapshot(card: fullWrapCard))
        defer { run.cancel() }

        await viewModel.dismissCard()
        XCTAssertEqual(fake.dismissWrapUpCardCalls, [F.s1Start])
        XCTAssertNil(viewModel.alert)

        fake.send(snapshot(card: compactWrapCard))
        let compact = await waitUntil { self.display(viewModel)?.card?.style == .compact }
        XCTAssertTrue(compact)

        viewModel.openWrapUp()
        XCTAssertEqual(viewModel.presented, .wrapUp(WrapUpLaunch(sprintStart: F.s1Start, rootStep: .sprintCheck)))
    }

    func test_SC_notNow_saveFails_alert_cardStaysFull_tryAgainCallsAgain() async {
        // Given "Not now" fails to save; Then an alert is shown and the card stays full;
        // When "Try Again" is tapped; Then dismissWrapUpCard is called again.
        let (viewModel, fake, run) = await loaded(snapshot(card: fullWrapCard))
        defer { run.cancel() }
        fake.dismissWrapUpCardError = .saveFailed

        await viewModel.dismissCard()

        XCTAssertNotNil(viewModel.alert)
        XCTAssertEqual(display(viewModel)?.card?.style, .full)

        fake.dismissWrapUpCardError = nil
        await viewModel.retryAfterAlert()
        XCTAssertEqual(fake.dismissWrapUpCardCalls, [F.s1Start, F.s1Start])
        XCTAssertNil(viewModel.alert)
    }

    // MARK: The More menu entry (SP AC-60; PL AC-27, AC-38)

    func test_SP_AC60_planMenuTitle_followsTheEntry() async {
        // Given sprint 1 (entry "Plan next sprint") and day 1 of sprint 2 (entry "Plan this sprint");
        // Then the More menu entry reads accordingly.
        let (next, _, nextRun) = await loaded(snapshot(card: nil, planningEntry: .planNextSprint,
                                                     today: W.day(2030, 1, 3), dayNumber: 5))
        defer { nextRun.cancel() }
        XCTAssertEqual(display(next)?.planMenuTitle, "Plan next sprint")

        let (this, _, thisRun) = await loaded(snapshot(card: nil, planningEntry: .planThisSprint,
                                                     sprint: F.sprint2, today: F.s2Start, dayNumber: 1))
        defer { thisRun.cancel() }
        XCTAssertEqual(display(this)?.planMenuTitle, "Plan this sprint")
    }

    func test_SP_AC60_openPlanning_opensTheFlowOnPlanning_forTheCurrentSprint() async {
        // Given day 1 of sprint 2 (entry "Plan this sprint", no card); When the More menu entry is chosen;
        // Then S-03 opens for sprint 2 rooted on this-sprint planning.
        let (viewModel, _, run) = await loaded(snapshot(card: nil, planningEntry: .planThisSprint,
                                                        sprint: F.sprint2, today: F.s2Start, dayNumber: 1))
        defer { run.cancel() }

        viewModel.openPlanning()

        XCTAssertEqual(viewModel.presented,
                       .wrapUp(WrapUpLaunch(sprintStart: F.s2Start, rootStep: .planning(.planThisSprint))))
    }

    func test_SP_AC60_openPlanning_nextSprintEntry_opensNextSprintPlanning() async {
        // Given sprint 1 on Thu 3 Jan (entry "Plan next sprint"); When chosen; Then S-03 opens on next-sprint planning.
        let (viewModel, _, run) = await loaded(snapshot(card: nil, planningEntry: .planNextSprint,
                                                        today: W.day(2030, 1, 3), dayNumber: 5))
        defer { run.cancel() }

        viewModel.openPlanning()

        XCTAssertEqual(viewModel.presented,
                       .wrapUp(WrapUpLaunch(sprintStart: F.s1Start, rootStep: .planning(.planNextSprint))))
    }
}
