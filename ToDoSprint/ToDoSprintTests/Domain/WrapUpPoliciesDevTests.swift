import Foundation
import XCTest
@testable import ToDoSprint

/// Developer checks for Track A's iteration 4 rules (SC TSD 7.1 to 7.4). Not the test-engineer's suite.
final class WrapUpPoliciesDevTests: XCTestCase {
    private let sprint = Fixtures.twoWeekSprintOne()
    private let checkDay = Fixtures.day(2030, 1, 11)

    func test_checkDayNumber_everyLength() {
        XCTAssertEqual((1...4).map { NinetyPercentPolicy.checkDayNumber(for: Fixtures.weeks($0)) }, [6, 13, 19, 26])
        XCTAssertEqual(NinetyPercentPolicy.checkDay(of: sprint), checkDay)
    }

    func test_checkPeriod_bounds() {
        XCTAssertFalse(NinetyPercentPolicy.isInCheckPeriod(sprint, today: checkDay.adding(days: -1)))
        XCTAssertTrue(NinetyPercentPolicy.isInCheckPeriod(sprint, today: checkDay))
        XCTAssertTrue(NinetyPercentPolicy.isInCheckPeriod(sprint, today: Fixtures.sprintOneLastDay))
        XCTAssertFalse(NinetyPercentPolicy.isInCheckPeriod(sprint, today: Fixtures.sprintTwoStart))
    }

    func test_carry_countPlusOne_toNextSprint_otherwiseRejected() {
        let schedule = Fixtures.scheduleSprintOne(evaluatedThrough: checkDay)
        let task = makeTask(carried: 2)
        let carried = try? SprintCarryPolicy.carry(task, placement: .thisSprint, schedule: schedule).get()
        XCTAssertEqual(carried?.sprintMembership, SprintMembership(sprintStart: Fixtures.sprintTwoStart, carriedCount: 3))
        XCTAssertEqual(SprintCarryPolicy.carry(task, placement: .nextSprint, schedule: schedule), .failure(.noLongerUndecided))
    }

    func test_card_table() {
        let full = WrapUpCardMemory(sprintStart: sprint.start, isCompact: false)
        let compact = WrapUpCardMemory(sprintStart: sprint.start, isCompact: true)
        let stale = WrapUpCardMemory(sprintStart: sprint.start.adding(days: -14), isCompact: true)

        let before = evaluate(today: checkDay.adding(days: -1), memory: nil, unfinished: 2)
        XCTAssertNil(before.card)
        XCTAssertNil(before.memoryToRecord)

        let appears = evaluate(today: checkDay, memory: stale, unfinished: 1)
        XCTAssertEqual(appears.card?.presentation, .full)
        XCTAssertEqual(appears.memoryToRecord, full)

        XCTAssertNil(evaluate(today: checkDay, memory: nil, unfinished: 0).card)
        XCTAssertNil(evaluate(today: checkDay, memory: full, unfinished: 1).memoryToRecord)

        let nothingLeft = evaluate(today: checkDay, memory: full, unfinished: 0)
        XCTAssertEqual(nothingLeft.card?.presentation, .compact)
        XCTAssertEqual(nothingLeft.memoryToRecord, compact)
        XCTAssertEqual(nothingLeft.card?.startStep, .sprintCheck)

        let staysCompact = evaluate(today: checkDay, memory: compact, unfinished: 3)
        XCTAssertEqual(staysCompact.card?.presentation, .compact)
        XCTAssertNil(staysCompact.memoryToRecord)
    }

    func test_card_clockSetBack_keepsCurrentState_recordsNothing() {
        let full = WrapUpCardMemory(sprintStart: sprint.start, isCompact: false)
        let setBack = evaluate(today: sprint.start.adding(days: -3), memory: full, unfinished: 0)
        XCTAssertEqual(setBack.card?.presentation, .full)
        XCTAssertNil(setBack.memoryToRecord)
    }

    func test_card_titleAndStartStep() {
        let plan = evaluate(today: checkDay, memory: nil, unfinished: 0, suggestions: 2)
        XCTAssertEqual(plan.card?.title, .planNextSprint)
        XCTAssertEqual(plan.card?.startStep, .planning(.planNextSprint))
        let wrap = evaluate(today: checkDay, memory: nil, unfinished: 1, suggestions: 2)
        XCTAssertEqual(wrap.card?.title, .wrapUpThisSprint)
        XCTAssertEqual(wrap.card?.startStep, .sprintCheck)
    }

    func test_cardDisplay_detailCopy() {
        let card = WrapUpCard(sprintStart: sprint.start, title: .wrapUpThisSprint, presentation: .full,
                              unfinishedCount: 3, suggestionCount: 2, startStep: .sprintCheck)
        let display = WrapUpCardDisplayMapper.display(for: card)
        XCTAssertEqual(display.detail, "3 tasks to decide · 2 tasks due in the next sprint")
        XCTAssertEqual(display.accessibilityLabel, "Wrap up this sprint, 3 tasks to decide, 2 tasks due in the next sprint")
        XCTAssertTrue(display.showsNotNow)
        XCTAssertEqual(WrapUpCardDisplayMapper.detailParts(unfinishedCount: 0, suggestionCount: 1),
                       ["1 task is due in the next sprint."])
        XCTAssertEqual(WrapUpCardDisplayMapper.detailParts(unfinishedCount: 0, suggestionCount: 0), ["Nothing left to decide"])
    }

    private func evaluate(today: CalendarDay, memory: WrapUpCardMemory?, unfinished: Int,
                          suggestions: Int = 0) -> WrapUpCardEvaluation {
        WrapUpCardPolicy.evaluate(currentSprint: sprint, today: today, memory: memory,
                                  unfinishedCount: unfinished, suggestionCount: suggestions)
    }

    private func makeTask(carried: Int) -> Task {
        Task(id: TaskID(rawValue: UUID()), title: "Call bank", effort: Effort(points: 2)!, deadline: .someday,
             bucketID: BucketID(rawValue: UUID()),
             sprintMembership: SprintMembership(sprintStart: Fixtures.sprintOneStart, carriedCount: carried),
             createdAt: Date(timeIntervalSince1970: 0))
    }
}
