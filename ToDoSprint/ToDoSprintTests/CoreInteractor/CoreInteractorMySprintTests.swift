import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+MySprint (iteration 0 header snapshot) with fake Managers.
@MainActor
final class CoreInteractorMySprintTests: XCTestCase {

    private func firstSnapshot(schedule: SprintSchedule, today: CalendarDay) async -> MySprintSnapshot? {
        let interactor = CoreInteractor(sprintManager: FakeSprintManager(schedule: schedule),
                                        dayManager: FakeDayManager(today: today))
        let recorder = StreamRecorder(interactor.mySprintUpdates())
        defer { recorder.cancel() }
        return await recorder.waitForValues(1).first
    }

    func test_SP_AC5_mySprintSnapshot_dayFiveOfFourteen() async {
        // Given sprint 1 runs Sun 30 Dec 2029 to Sat 12 Jan 2030 and today is Thu 3 Jan;
        // When My Sprint subscribes;
        // Then the snapshot has today, the active sprint and the position Day 5 of 14, last day Sat 12 Jan;
        // iteration 4: the More menu entry is "Plan next sprint" (sprint 1) and there is no wrap-up card
        // (day 5 is before the check day).
        let today = Fixtures.day(2030, 1, 3)
        let snapshot = await firstSnapshot(schedule: Fixtures.scheduleSprintOne(evaluatedThrough: today), today: today)

        let sprint = Fixtures.twoWeekSprintOne()
        XCTAssertEqual(snapshot, MySprintSnapshot(
            today: today,
            sprint: sprint,
            position: SprintPosition(dayNumber: 5, lengthInDays: 14, lastDay: Fixtures.sprintOneLastDay),
            nextSprint: Sprint(start: sprint.nextSprintStart, length: sprint.length),
            thisSprintTasks: [],
            nextSprintTasks: [],
            doneTasks: [],
            effort: .zero,
            nextSprintEffort: .zero,
            hasPullCandidates: false,
            planningEntry: .planNextSprint,
            wrapUpCard: nil
        ))
    }

    func test_SP_AC5_mySprintSnapshot_rightAfterOnboarding_isDayOne() async {
        // Given sprint 1 started today Sun 30 Dec; When My Sprint subscribes; Then Day 1 of 14.
        let snapshot = await firstSnapshot(schedule: Fixtures.firstScheduleTwoWeeks(), today: Fixtures.sprintOneStart)

        XCTAssertEqual(snapshot?.position, SprintPosition(dayNumber: 1, lengthInDays: 14, lastDay: Fixtures.sprintOneLastDay))
    }

    func test_SP_AC45_mySprintSnapshot_lastDay_isDayFourteenAndSprintStillActive() async {
        // Given today is the last day, Sat 12 Jan; When My Sprint subscribes;
        // Then Day 14 of 14, last day Sat 12 Jan, and the active sprint is still sprint 1.
        let today = Fixtures.sprintOneLastDay
        let schedule = Fixtures.scheduleSprintOne(evaluatedThrough: today)
        let snapshot = await firstSnapshot(schedule: schedule, today: today)

        XCTAssertEqual(snapshot?.sprint, Fixtures.twoWeekSprintOne())
        XCTAssertEqual(snapshot?.position, SprintPosition(dayNumber: 14, lengthInDays: 14, lastDay: Fixtures.sprintOneLastDay))
    }

    func test_SP_AC11_mySprintSnapshot_showsTheOneCurrentSprint() async {
        // Given a schedule whose next length differs from the current sprint's (3 weeks next, 2 weeks now);
        // When My Sprint subscribes; Then the snapshot's sprint is exactly the schedule's current sprint, 14 days.
        let schedule = SprintSchedule(firstSprintStart: Fixtures.sprintOneStart, currentSprint: Fixtures.twoWeekSprintOne(),
                                      nextLength: Fixtures.weeks(3), previousSprintStart: nil, evaluatedThrough: Fixtures.day(2030, 1, 3))
        let snapshot = await firstSnapshot(schedule: schedule, today: Fixtures.day(2030, 1, 3))

        XCTAssertEqual(snapshot?.sprint, Fixtures.twoWeekSprintOne())
        XCTAssertEqual(snapshot?.position.lengthInDays, 14)
    }

    func test_SP_AC5_mySprintSnapshot_updatesWhenScheduleChanges() async {
        // Given My Sprint is subscribed to sprint 1;
        // When the stored schedule changes to a 1-week sprint starting Thu 3 Jan;
        // Then a new snapshot with that sprint and its position follows.
        let today = Fixtures.day(2030, 1, 3)
        let sprintManager = FakeSprintManager(schedule: Fixtures.scheduleSprintOne(evaluatedThrough: today))
        let interactor = CoreInteractor(sprintManager: sprintManager, dayManager: FakeDayManager(today: today))
        let recorder = StreamRecorder(interactor.mySprintUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        let oneWeek = Sprint(start: today, length: Fixtures.weeks(1), lastDay: Fixtures.day(2030, 1, 9), nextSprintStart: Fixtures.day(2030, 1, 10))
        sprintManager.setSchedule(SprintSchedule(firstSprintStart: today, currentSprint: oneWeek, nextLength: Fixtures.weeks(1),
                                                 previousSprintStart: nil, evaluatedThrough: today))
        let snapshots = await recorder.waitForValues(2)

        XCTAssertEqual(snapshots.count, 2)
        XCTAssertEqual(snapshots.last?.sprint, oneWeek)
        XCTAssertEqual(snapshots.last?.position, SprintPosition(dayNumber: 1, lengthInDays: 7, lastDay: Fixtures.day(2030, 1, 9)))
    }

    func test_SP_AC5_mySprintSnapshot_beforeCheckDay_noCard_planNextSprintEntry() async {
        // Given sprint 1 on Thu 3 Jan (day 5); When My Sprint subscribes;
        // Then there is no wrap-up card and the More menu entry is "Plan next sprint".
        let today = Fixtures.day(2030, 1, 3)
        let snapshot = await firstSnapshot(schedule: Fixtures.scheduleSprintOne(evaluatedThrough: today), today: today)

        XCTAssertNil(snapshot?.wrapUpCard)
        XCTAssertEqual(snapshot?.planningEntry, .planNextSprint)
    }
}

/// Iteration 4 (Track A): `MySprintSnapshot.wrapUpCard` and `planningEntry` (SC TSD 6.3, SP TSD 5.1),
/// merged with the card memory and the day. Sprint 1 (2 weeks), check day Fri 11 Jan 2030.
/// The card evaluation counts next-sprint suggestions through Track B's `nextSprintSuggestions`.
@MainActor
final class CoreInteractorMySprintWrapUpCardTests: XCTestCase {
    typealias W = WrapUpFixtures
    typealias F = RolloverFixtures

    private func rig(_ tasks: [ToDoSprint.Task], today: CalendarDay, schedule: SprintSchedule? = nil,
                     memory: WrapUpCardMemory? = nil) -> DayEvaluationRig {
        let rig = DayEvaluationRig(schedule: schedule ?? W.sprint1(evaluatedThrough: today), tasks: tasks, today: today)
        rig.sprints.setCardMemory(memory)
        return rig
    }

    private func latest(_ recorder: StreamRecorder<MySprintSnapshot>,
                        where condition: @escaping (MySprintSnapshot) -> Bool) async -> MySprintSnapshot? {
        _ = await waitUntil { recorder.values.last.map(condition) ?? false }
        return recorder.values.last
    }

    func test_SC_AC1_checkDayBegins_snapshotHasFullWrapUpCard() async {
        // Given the check day Fri 11 Jan with two unfinished tasks and no card memory;
        // When My Sprint subscribes; Then the snapshot has a full "Wrap up this sprint" card, 2 to decide,
        // starting on the check.
        let rig = rig([W.callBank, W.fixBike], today: W.checkDay)
        let recorder = StreamRecorder(rig.interactor.mySprintUpdates())
        defer { recorder.cancel() }

        let snapshot = await recorder.waitForValues(1).first

        XCTAssertEqual(snapshot?.wrapUpCard, W.card(title: .wrapUpThisSprint, presentation: .full, unfinished: 2,
                                                    suggestions: 0, startStep: .sprintCheck))
    }

    func test_SC_AC2_dayBeforeCheckDay_noCard() async {
        // Given Thu 10 Jan with unfinished tasks; When My Sprint subscribes; Then no card.
        let rig = rig([W.callBank], today: W.dayBeforeCheck)
        let recorder = StreamRecorder(rig.interactor.mySprintUpdates())
        defer { recorder.cancel() }

        let snapshot = await recorder.waitForValues(1).first

        XCTAssertNotNil(snapshot)
        XCTAssertNil(snapshot?.wrapUpCard)
    }

    func test_SC_AC15_checkDay_allDone_noSuggestions_noCard() async {
        // Given the check day with every sprint task done and nothing to suggest; Then no card.
        let rig = rig([W.bookDentist, W.payRent], today: W.checkDay)
        let recorder = StreamRecorder(rig.interactor.mySprintUpdates())
        defer { recorder.cancel() }

        let snapshot = await recorder.waitForValues(1).first

        XCTAssertNotNil(snapshot)
        XCTAssertNil(snapshot?.wrapUpCard)
    }

    func test_SC_AC39_checkDay_allDone_suggestionOnly_planNextSprintCard() async {
        // Given the check day, every sprint task done, and "Tax return" (Soft due Sun 20 Jan, no sprint) to suggest;
        // Then the card reads "Plan next sprint" and opens planning for the next sprint.
        let rig = rig([W.bookDentist, W.taxReturn], today: W.checkDay)
        let recorder = StreamRecorder(rig.interactor.mySprintUpdates())
        defer { recorder.cancel() }

        let snapshot = await recorder.waitForValues(1).first

        XCTAssertEqual(snapshot?.wrapUpCard, W.card(title: .planNextSprint, presentation: .full, unfinished: 0,
                                                    suggestions: 1, startStep: .planning(.planNextSprint)))
    }

    func test_SC_AC46_dayBecomesCheckDay_cardAppears_withoutRelaunch() async {
        // Given My Sprint is open on Thu 10 Jan (no card); When midnight passes and the evaluation for the
        // check day is written; Then a snapshot with the full card follows.
        let rig = rig([W.callBank], today: W.dayBeforeCheck)
        let recorder = StreamRecorder(rig.interactor.mySprintUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        rig.day.moveTo(W.checkDay)
        await rig.interactor.evaluateDay()

        let snapshot = await latest(recorder) { $0.wrapUpCard != nil }
        XCTAssertEqual(snapshot?.wrapUpCard?.presentation, .full)
        XCTAssertEqual(snapshot?.today, W.checkDay)
    }

    func test_SC_AC25_lengthChangedMidSprint_cardOnTheOriginalCheckDay() async {
        // Given sprint 1 is 2 weeks and the next length was changed to 1 week;
        // When My Sprint shows Fri 4 Jan (a 1-week check day) and Fri 11 Jan;
        // Then no card on Fri 4 Jan, a card on Fri 11 Jan.
        let early = rig([W.callBank], today: W.day(2030, 1, 4),
                        schedule: W.sprint1(evaluatedThrough: W.day(2030, 1, 4), nextLength: Fixtures.weeks(1)))
        let earlyRecorder = StreamRecorder(early.interactor.mySprintUpdates())
        defer { earlyRecorder.cancel() }
        let earlySnapshot = await earlyRecorder.waitForValues(1).first
        XCTAssertNotNil(earlySnapshot)
        XCTAssertNil(earlySnapshot?.wrapUpCard)

        let onTime = rig([W.callBank], today: W.checkDay,
                         schedule: W.sprint1(evaluatedThrough: W.checkDay, nextLength: Fixtures.weeks(1)))
        let onTimeRecorder = StreamRecorder(onTime.interactor.mySprintUpdates())
        defer { onTimeRecorder.cancel() }
        let onTimeSnapshot = await onTimeRecorder.waitForValues(1).first
        XCTAssertEqual(onTimeSnapshot?.wrapUpCard?.presentation, .full)
    }

    func test_SP_AC58_cardMemoryChange_reemitsSnapshot_compactCard() async {
        // Given My Sprint shows a full card; When the card memory becomes compact (Not now, from elsewhere);
        // Then a new snapshot with the compact card follows, with no task change.
        let rig = rig([W.callBank], today: W.checkDay, memory: W.memory(compact: false))
        let recorder = StreamRecorder(rig.interactor.mySprintUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        rig.sprints.setCardMemory(W.memory(compact: true))

        let snapshot = await latest(recorder) { $0.wrapUpCard?.presentation == .compact }
        XCTAssertEqual(snapshot?.wrapUpCard, W.card(title: .wrapUpThisSprint, presentation: .compact, unfinished: 1,
                                                    suggestions: 0, startStep: .sprintCheck))
    }

    func test_SC_AC44_SP_AC59_fullCard_everythingHandled_compactNothingLeft() async throws {
        // Given a full card with one unfinished task; When it is marked done;
        // Then the snapshot's card is compact, nothing left, opening on the check ("Nothing left to decide.").
        let rig = rig([W.callBank], today: W.checkDay, memory: W.memory(compact: false))
        let recorder = StreamRecorder(rig.interactor.mySprintUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await rig.interactor.markDone(W.callBank.id)

        let snapshot = await latest(recorder) { $0.doneTasks.count == 1 }
        XCTAssertEqual(snapshot?.wrapUpCard, W.card(title: .wrapUpThisSprint, presentation: .compact, unfinished: 0,
                                                    suggestions: 0, startStep: .sprintCheck))
    }

    func test_SC_clockSetBack_cardStaysVisibleInItsState() async {
        // Given a compact card was recorded and the clock is set back to Sat 5 Jan (the schedule stays
        // evaluated through Fri 11 Jan); When My Sprint shows; Then the compact card is still there.
        let rig = rig([W.callBank], today: W.setBackDay, schedule: W.sprint1(evaluatedThrough: W.checkDay),
                      memory: W.memory(compact: true))
        let recorder = StreamRecorder(rig.interactor.mySprintUpdates())
        defer { recorder.cancel() }

        let snapshot = await recorder.waitForValues(1).first

        XCTAssertEqual(snapshot?.wrapUpCard?.presentation, .compact)
    }

    func test_SC_AC41_SP_AC60_newSprintDayOne_cardGone_planThisSprintEntry() async {
        // Given sprint 2 started Sun 13 Jan and sprint 1's card memory is stored; When My Sprint shows day 1;
        // Then no card (it is gone with its sprint, and none for this-sprint planning) and the More menu
        // entry is "Plan this sprint".
        let task = F.with(W.callBank, membership: F.membership(F.s2Start, carried: 1))
        let rig = rig([task], today: F.s2Start, schedule: F.inSprint2(evaluatedThrough: F.s2Start),
                      memory: W.memory(compact: true))
        let recorder = StreamRecorder(rig.interactor.mySprintUpdates())
        defer { recorder.cancel() }

        let snapshot = await recorder.waitForValues(1).first

        XCTAssertNotNil(snapshot)
        XCTAssertNil(snapshot?.wrapUpCard)
        XCTAssertEqual(snapshot?.planningEntry, .planThisSprint)
    }

    func test_SP_AC60_secondSprint_dayThree_planNextSprintEntry() async {
        // Given sprint 2 on Tue 15 Jan (day 3); Then the More menu entry is "Plan next sprint".
        let rig = rig([], today: W.day(2030, 1, 15), schedule: F.inSprint2(evaluatedThrough: W.day(2030, 1, 15)))
        let recorder = StreamRecorder(rig.interactor.mySprintUpdates())
        defer { recorder.cancel() }

        let snapshot = await recorder.waitForValues(1).first

        XCTAssertEqual(snapshot?.planningEntry, .planNextSprint)
    }

    func test_SP_AC60_firstSprint_dayOne_planNextSprintEntry() async {
        // Given sprint 1 on its first day; Then "Plan this sprint" is not available: the entry is "Plan next sprint".
        let rig = rig([], today: F.s1Start)
        let recorder = StreamRecorder(rig.interactor.mySprintUpdates())
        defer { recorder.cancel() }

        let snapshot = await recorder.waitForValues(1).first

        XCTAssertEqual(snapshot?.planningEntry, .planNextSprint)
        XCTAssertNil(snapshot?.wrapUpCard)
    }
}
