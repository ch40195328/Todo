import Foundation
import XCTest
@testable import ToDoSprint

/// WrapUpCardPolicy (SC TSD 7.4 and the decision of 2026-12-28 "Card when the clock is set back before
/// the check day"; SC AC-1, AC-2, AC-14, AC-15, AC-33, AC-35, AC-39, AC-41, AC-43, AC-44; SP AC-51,
/// AC-58, AC-59, AC-60). Every row has an explicit `today`. Sprint 1 is 2 weeks, check day Fri 11 Jan.
final class WrapUpCardPolicyTests: XCTestCase {
    typealias W = WrapUpFixtures
    typealias F = RolloverFixtures

    private func evaluate(
        today: CalendarDay,
        memory: WrapUpCardMemory?,
        unfinished: Int,
        suggestions: Int,
        sprint: Sprint = RolloverFixtures.sprint1
    ) -> WrapUpCardEvaluation {
        WrapUpCardPolicy.evaluate(currentSprint: sprint, today: today, memory: memory,
                                  unfinishedCount: unfinished, suggestionCount: suggestions)
    }

    private let noCard = WrapUpCardEvaluation(card: nil, memoryToRecord: nil)

    // MARK: No card before the check day (AC-2)

    func test_SC_AC2_beforeCheckDay_noMemory_noCard_nothingRecorded() {
        // Given today is the first day, day 5 or the day before the check day, with unfinished tasks and
        // suggestions and no memory; When the card is evaluated; Then no card and nothing to record.
        for today in [F.s1Start, W.day(2030, 1, 3), W.dayBeforeCheck] {
            XCTAssertEqual(evaluate(today: today, memory: nil, unfinished: 3, suggestions: 2), noCard, "\(today)")
        }
    }

    // MARK: The card on the check day (AC-1, AC-15, AC-39)

    func test_SC_AC1_checkDay_unfinished_noMemory_fullWrapUpCard_opensCheck_recordsFull() {
        // Given the check day begins, 2 unfinished tasks, no suggestions, no memory;
        // When the card is evaluated; Then a full "Wrap up this sprint" card that starts on the check,
        // and the memory (sprint 1, full) is to be recorded.
        let result = evaluate(today: W.checkDay, memory: nil, unfinished: 2, suggestions: 0)

        XCTAssertEqual(result, WrapUpCardEvaluation(
            card: W.card(title: .wrapUpThisSprint, presentation: .full, unfinished: 2, suggestions: 0, startStep: .sprintCheck),
            memoryToRecord: W.memory(compact: false)
        ))
    }

    func test_SC_AC1_checkDay_unfinishedAndSuggestions_fullWrapUpCard_opensCheckFirst() {
        // Given the check day, 3 unfinished and 2 suggestions, no memory;
        // Then a full "Wrap up this sprint" card that starts on the check; record full.
        let result = evaluate(today: W.checkDay, memory: nil, unfinished: 3, suggestions: 2)

        XCTAssertEqual(result, WrapUpCardEvaluation(
            card: W.card(title: .wrapUpThisSprint, presentation: .full, unfinished: 3, suggestions: 2, startStep: .sprintCheck),
            memoryToRecord: W.memory(compact: false)
        ))
    }

    func test_SC_AC15_checkDay_nothingUnfinished_noSuggestions_noCard() {
        // Given the check day, every task done (or none), no suggestions, no memory;
        // Then no card and nothing recorded.
        XCTAssertEqual(evaluate(today: W.checkDay, memory: nil, unfinished: 0, suggestions: 0), noCard)
    }

    func test_SC_AC15_AC39_checkDay_allDone_suggestionsOnly_fullPlanNextSprintCard_opensPlanning() {
        // Given the check day, nothing unfinished, 2 suggestions, no memory;
        // Then a full "Plan next sprint" card that opens planning directly; record full.
        let result = evaluate(today: W.checkDay, memory: nil, unfinished: 0, suggestions: 2)

        XCTAssertEqual(result, WrapUpCardEvaluation(
            card: W.card(title: .planNextSprint, presentation: .full, unfinished: 0, suggestions: 2,
                         startStep: .planning(.planNextSprint)),
            memoryToRecord: W.memory(compact: false)
        ))
    }

    func test_SC_AC38_everyLength_cardOnItsOwnCheckDay_notTheDayBefore() {
        // Given sprints of 1 to 4 weeks with unfinished tasks and no memory;
        // When evaluated on the day before the check day and on the check day;
        // Then no card the day before, a full card on the check day.
        let rows: [(Sprint, CalendarDay)] = [
            (W.oneWeekSprint, W.day(2030, 1, 4)), (W.twoWeekSprint, W.day(2030, 1, 11)),
            (W.threeWeekSprint, W.day(2030, 1, 17)), (W.fourWeekSprint, W.day(2030, 1, 24)),
        ]
        for (sprint, checkDay) in rows {
            let before = evaluate(today: checkDay.adding(days: -1), memory: nil, unfinished: 1, suggestions: 0, sprint: sprint)
            XCTAssertNil(before.card, "\(sprint.length.days) days: day before")
            let on = evaluate(today: checkDay, memory: nil, unfinished: 1, suggestions: 0, sprint: sprint)
            XCTAssertEqual(on.card?.presentation, .full, "\(sprint.length.days) days: check day")
        }
    }

    // MARK: Appears later in the period (AC-43, SP AC-58)

    func test_SC_AC43_laterInPeriod_noMemory_somethingArrives_fullCard_recordsFull() {
        // Given the check day began with nothing to show (no card), and on the last day an unfinished task
        // arrives; When evaluated; Then the card appears full and is recorded.
        XCTAssertEqual(evaluate(today: W.checkDay, memory: nil, unfinished: 0, suggestions: 0), noCard)

        let result = evaluate(today: W.lastDay, memory: nil, unfinished: 1, suggestions: 0)

        XCTAssertEqual(result, WrapUpCardEvaluation(
            card: W.card(title: .wrapUpThisSprint, presentation: .full, unfinished: 1, suggestions: 0, startStep: .sprintCheck),
            memoryToRecord: W.memory(compact: false)
        ))
    }

    func test_SC_AC43_laterInPeriod_suggestionArrives_fullPlanCard() {
        // Given the last day, nothing unfinished, a deadline edited into the next sprint (1 suggestion), no memory;
        // Then a full "Plan next sprint" card, recorded.
        let result = evaluate(today: W.lastDay, memory: nil, unfinished: 0, suggestions: 1)

        XCTAssertEqual(result.card?.title, .planNextSprint)
        XCTAssertEqual(result.card?.presentation, .full)
        XCTAssertEqual(result.memoryToRecord, W.memory(compact: false))
    }

    // MARK: Full memory (recorded)

    func test_SC_AC1_fullMemory_somethingLeft_fullCard_nothingToRecord() {
        // Given a full card is recorded and something is left; Then the card stays full, nothing new to record.
        let result = evaluate(today: W.lastDay, memory: W.memory(compact: false), unfinished: 1, suggestions: 3)

        XCTAssertEqual(result, WrapUpCardEvaluation(
            card: W.card(title: .wrapUpThisSprint, presentation: .full, unfinished: 1, suggestions: 3, startStep: .sprintCheck),
            memoryToRecord: nil
        ))
    }

    func test_SC_AC44_SP_AC59_fullMemory_everythingHandled_compactCard_recordsCompact_opensNothingLeft() {
        // Given a full card is recorded and now nothing is unfinished and no suggestion is left;
        // Then the card is compact "Wrap up this sprint", opening it starts on the check
        // ("Nothing left to decide."), and compact is to be recorded.
        let result = evaluate(today: W.checkDay, memory: W.memory(compact: false), unfinished: 0, suggestions: 0)

        XCTAssertEqual(result, WrapUpCardEvaluation(
            card: W.card(title: .wrapUpThisSprint, presentation: .compact, unfinished: 0, suggestions: 0, startStep: .sprintCheck),
            memoryToRecord: W.memory(compact: true)
        ))
        XCTAssertEqual(result.card?.isNothingLeft, true)
    }

    func test_SC_AC39_fullMemory_lastUnfinishedDecided_suggestionsLeft_fullPlanCard() {
        // Given a full card recorded, the check decided everything, suggestions remain;
        // Then the card is still full, reads "Plan next sprint" and opens planning; nothing new to record.
        let result = evaluate(today: W.checkDay, memory: W.memory(compact: false), unfinished: 0, suggestions: 2)

        XCTAssertEqual(result, WrapUpCardEvaluation(
            card: W.card(title: .planNextSprint, presentation: .full, unfinished: 0, suggestions: 2,
                         startStep: .planning(.planNextSprint)),
            memoryToRecord: nil
        ))
    }

    // MARK: Compact memory (Not now, closing the flow, nothing left) never returns to full

    func test_SC_AC14_SP_AC51_compactMemory_unfinished_compactCard_reopensCheck_nothingToRecord() {
        // Given the user dismissed the card ("Not now") with 3 tasks undecided;
        // Then the card is compact, still opens the check, and nothing is recorded.
        let result = evaluate(today: W.checkDay, memory: W.memory(compact: true), unfinished: 3, suggestions: 0)

        XCTAssertEqual(result, WrapUpCardEvaluation(
            card: W.card(title: .wrapUpThisSprint, presentation: .compact, unfinished: 3, suggestions: 0, startStep: .sprintCheck),
            memoryToRecord: nil
        ))
    }

    func test_SC_AC33_compactMemory_newUnfinishedArrives_staysCompact_countsUpdate() {
        // Given a compact card with nothing left, then an unfinished task is added on the last day;
        // Then the card stays compact (no new prompt), its count is 1, and nothing is recorded.
        let before = evaluate(today: W.checkDay, memory: W.memory(compact: true), unfinished: 0, suggestions: 0)
        XCTAssertEqual(before.card?.presentation, .compact)

        let after = evaluate(today: W.lastDay, memory: W.memory(compact: true), unfinished: 1, suggestions: 1)

        XCTAssertEqual(after, WrapUpCardEvaluation(
            card: W.card(title: .wrapUpThisSprint, presentation: .compact, unfinished: 1, suggestions: 1, startStep: .sprintCheck),
            memoryToRecord: nil
        ))
    }

    func test_SC_AC44_compactMemory_nothingLeft_staysCompact_untilLastDay() {
        // Given a compact card with nothing left; When evaluated on the check day and on the last day;
        // Then a compact "Wrap up this sprint" card both days, starting on the check; nothing recorded.
        for today in [W.checkDay, W.lastDay] {
            XCTAssertEqual(evaluate(today: today, memory: W.memory(compact: true), unfinished: 0, suggestions: 0),
                           WrapUpCardEvaluation(
                            card: W.card(title: .wrapUpThisSprint, presentation: .compact, unfinished: 0, suggestions: 0,
                                         startStep: .sprintCheck),
                            memoryToRecord: nil), "\(today)")
        }
    }

    func test_SC_AC39_compactMemory_suggestionsOnly_compactPlanCard_opensPlanning() {
        // Given a compact card, nothing unfinished, 2 suggestions; Then compact "Plan next sprint", opens planning.
        let result = evaluate(today: W.checkDay, memory: W.memory(compact: true), unfinished: 0, suggestions: 2)

        XCTAssertEqual(result.card, W.card(title: .planNextSprint, presentation: .compact, unfinished: 0, suggestions: 2,
                                           startStep: .planning(.planNextSprint)))
        XCTAssertNil(result.memoryToRecord)
    }

    // MARK: After the sprint ends; stale memory (AC-35, AC-41)

    func test_SC_AC41_dayAfterLastDay_currentMemory_noCard() {
        // Given sprint 1 is still stored as current but today is Sun 13 Jan (after its last day) and its
        // card was compact; When evaluated; Then no card and nothing recorded (the card is gone).
        for memory in [W.memory(compact: true), W.memory(compact: false), nil] {
            XCTAssertEqual(evaluate(today: F.s2Start, memory: memory, unfinished: 2, suggestions: 1), noCard, "\(String(describing: memory))")
        }
    }

    func test_SC_AC41_PL_AC27_newSprint_daysOneAndTwo_staleMemory_noCard() {
        // Given sprint 2 is current (days 1 and 2), the memory belongs to sprint 1;
        // Then no card (no card for this-sprint planning) and nothing recorded.
        for today in [F.s2Start, W.day(2030, 1, 14)] {
            XCTAssertEqual(evaluate(today: today, memory: W.memory(compact: true), unfinished: 2, suggestions: 2,
                                    sprint: F.sprint2), noCard, "\(today)")
        }
    }

    func test_SC_AC35_staleMemory_treatedAsNone_onTheNewSprintsCheckDay() {
        // Given sprint 2 is current on its check day Fri 25 Jan, and the stored memory is sprint 1's compact card;
        // When evaluated with unfinished tasks; Then a full card for sprint 2 is shown and recorded.
        let result = evaluate(today: W.sprint2CheckDay, memory: W.memory(compact: true), unfinished: 2, suggestions: 0,
                              sprint: F.sprint2)

        XCTAssertEqual(result, WrapUpCardEvaluation(
            card: W.card(F.s2Start, title: .wrapUpThisSprint, presentation: .full, unfinished: 2, suggestions: 0,
                         startStep: .sprintCheck),
            memoryToRecord: W.memory(F.s2Start, compact: false)
        ))
    }

    func test_SC_AC15_staleMemory_newSprintCheckDay_nothingToShow_noCard() {
        // Given sprint 2's check day, sprint 1's full memory stored, nothing to show; Then no card.
        XCTAssertEqual(evaluate(today: W.sprint2CheckDay, memory: W.memory(compact: false), unfinished: 0, suggestions: 0,
                                sprint: F.sprint2), noCard)
    }

    // MARK: Clock set back before the check day (decision 2026-12-28)

    func test_SC_clockSetBack_fullMemory_cardStaysFull_nothingWritten() {
        // Given a full card was recorded on the check day and the clock is set back to Sat 5 Jan;
        // When evaluated; Then the card stays visible in its current (full) state and nothing is recorded.
        let result = evaluate(today: W.setBackDay, memory: W.memory(compact: false), unfinished: 2, suggestions: 1)

        XCTAssertEqual(result, WrapUpCardEvaluation(
            card: W.card(title: .wrapUpThisSprint, presentation: .full, unfinished: 2, suggestions: 1, startStep: .sprintCheck),
            memoryToRecord: nil
        ))
    }

    func test_SC_clockSetBack_compactMemory_cardStaysCompact_nothingWritten() {
        // Given a compact card and the clock set back to Sat 5 Jan; Then the card stays compact; nothing recorded.
        let result = evaluate(today: W.setBackDay, memory: W.memory(compact: true), unfinished: 1, suggestions: 0)

        XCTAssertEqual(result, WrapUpCardEvaluation(
            card: W.card(title: .wrapUpThisSprint, presentation: .compact, unfinished: 1, suggestions: 0, startStep: .sprintCheck),
            memoryToRecord: nil
        ))
    }

    func test_SC_clockSetBack_fullMemory_nothingLeft_staysFull_nothingWritten() {
        // Given a full card and the clock set back to Sat 5 Jan, and now nothing is left to show;
        // Then the card keeps its current (full) state and nothing is written (the set-back rule writes nothing).
        let result = evaluate(today: W.setBackDay, memory: W.memory(compact: false), unfinished: 0, suggestions: 0)

        XCTAssertEqual(result.card?.presentation, .full)
        XCTAssertNil(result.memoryToRecord)
    }

    func test_SC_clockSetBack_beforeTheSprintStart_compactMemory_cardStays() {
        // Given a compact card and the clock set back to Fri 28 Dec 2029 (before the sprint start; the sprint never
        // moves back); Then the card is still shown compact until the sprint ends; nothing recorded.
        let result = evaluate(today: W.day(2029, 12, 28), memory: W.memory(compact: true), unfinished: 1, suggestions: 0)

        XCTAssertEqual(result.card?.presentation, .compact)
        XCTAssertNil(result.memoryToRecord)
    }

    func test_SC_clockSetBack_noMemory_noCard() {
        // Given no card was ever recorded for sprint 1 and today is before the check day; Then no card.
        XCTAssertEqual(evaluate(today: W.setBackDay, memory: nil, unfinished: 2, suggestions: 1), noCard)
    }

    func test_SC_clockSetBack_staleMemory_noCard() {
        // Given sprint 2 is current before its check day and the memory belongs to sprint 1; Then no card.
        XCTAssertEqual(evaluate(today: W.day(2030, 1, 20), memory: W.memory(compact: false), unfinished: 2, suggestions: 1,
                                sprint: F.sprint2), noCard)
    }

    // MARK: Title and start rules (AC-39)

    func test_SC_AC39_titleRule() {
        // Given each combination of unfinished and suggestion counts; Then the title is
        // "Wrap up this sprint" when anything is unfinished, "Plan next sprint" when only suggestions are left,
        // and "Wrap up this sprint" when nothing is left.
        let rows: [(Int, Int, WrapUpCardTitle)] = [
            (3, 0, .wrapUpThisSprint), (1, 2, .wrapUpThisSprint), (0, 2, .planNextSprint),
            (0, 1, .planNextSprint), (0, 0, .wrapUpThisSprint),
        ]
        for (unfinished, suggestions, title) in rows {
            XCTAssertEqual(WrapUpCardPolicy.title(unfinishedCount: unfinished, suggestionCount: suggestions), title,
                           "unfinished \(unfinished), suggestions \(suggestions)")
        }
    }

    func test_SC_AC39_startRule() {
        // Given each combination; Then the flow starts on the check when anything is unfinished, on planning
        // for the next sprint when only suggestions are left, and on the check ("Nothing left to decide.") otherwise.
        let rows: [(Int, Int, WrapUpStep)] = [
            (3, 0, .sprintCheck), (1, 2, .sprintCheck), (0, 2, .planning(.planNextSprint)),
            (0, 1, .planning(.planNextSprint)), (0, 0, .sprintCheck),
        ]
        for (unfinished, suggestions, step) in rows {
            XCTAssertEqual(WrapUpCardPolicy.startStep(unfinishedCount: unfinished, suggestionCount: suggestions), step,
                           "unfinished \(unfinished), suggestions \(suggestions)")
        }
    }
}
