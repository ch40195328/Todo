import Foundation
import XCTest
@testable import ToDoSprint

/// The card recorder `observeWrapUpCard()` (SC TSD 6.4) and "Not now" `dismissWrapUpCard(for:)` (SC TSD 6.6)
/// with fake Managers. The card is recorded even if My Sprint is never opened; user writes are plain sets
/// that always beat the recorder's compare-and-set. Sprint 1 (2 weeks), check day Fri 11 Jan 2030.
/// Note: the card evaluation counts next-sprint suggestions through Track B's `nextSprintSuggestions`.
@MainActor
final class CoreInteractorWrapUpCardTests: XCTestCase {
    typealias W = WrapUpFixtures
    typealias F = RolloverFixtures
    typealias Replacement = FakeSprintManager.CardReplacement

    private func rig(_ tasks: [ToDoSprint.Task], today: CalendarDay = WrapUpFixtures.checkDay,
                     evaluatedThrough: CalendarDay? = nil, memory: WrapUpCardMemory? = nil) -> DayEvaluationRig {
        let rig = DayEvaluationRig(schedule: W.sprint1(evaluatedThrough: evaluatedThrough ?? today), tasks: tasks, today: today)
        rig.sprints.setCardMemory(memory)
        return rig
    }

    private func startRecorder(_ rig: DayEvaluationRig) -> BackgroundRun {
        let interactor = rig.interactor
        return BackgroundRun { await interactor.observeWrapUpCard() }
    }

    // MARK: Recorder: a card now exists (AC-1, AC-43, AC-46)

    func test_SC_AC1_recorder_checkDay_recordsFullCard_withoutMySprintOpen() async {
        // Given the check day with an unfinished task and no card memory, and My Sprint never subscribed;
        // When the recorder runs; Then it records (sprint 1, full) with one compare-and-set from nil.
        let rig = rig([W.callBank])
        let run = startRecorder(rig)
        defer { run.cancel() }

        let recorded = await waitUntil { rig.sprints.storedCardMemory == W.memory(compact: false) }

        XCTAssertTrue(recorded, "stored: \(String(describing: rig.sprints.storedCardMemory))")
        XCTAssertEqual(rig.sprints.writtenCardReplacements,
                       [Replacement(expected: nil, updated: W.memory(compact: false), written: true)])
        XCTAssertEqual(rig.sprints.setCardMemoryCalls, [], "the recorder must use compare-and-set, never a plain set")
    }

    func test_SC_AC43_recorder_unfinishedAddedAfterCheckDayBegan_cardAppearsFull() async throws {
        // Given the check day began with nothing to show (all done, no suggestions): nothing is recorded;
        // When an unfinished task is added to the sprint; Then the card is recorded full.
        let rig = rig([W.bookDentist])
        let run = startRecorder(rig)
        defer { run.cancel() }
        await settle()
        XCTAssertNil(rig.sprints.storedCardMemory)

        try await rig.tasks.insert(F.task(20, title: "Plan offsite", membership: F.membership(F.s1Start)))

        let recorded = await waitUntil { rig.sprints.storedCardMemory == W.memory(compact: false) }
        XCTAssertTrue(recorded)
    }

    func test_SC_AC43_SP_AC58_recorder_deadlineEditedIntoNextSprint_cardAppears() async throws {
        // Given the check day with nothing unfinished and no suggestion ("Pay rent" is Someday, in no sprint);
        // When "Pay rent" gets a Soft deadline Sun 20 Jan (inside the next sprint);
        // Then planning has a suggestion and the card is recorded full.
        let rig = rig([W.bookDentist, W.payRent])
        let run = startRecorder(rig)
        defer { run.cancel() }
        await settle()
        XCTAssertNil(rig.sprints.storedCardMemory)

        try await rig.tasks.update(W.with(W.payRent, deadline: .soft(W.day(2030, 1, 20))))

        let recorded = await waitUntil { rig.sprints.storedCardMemory == W.memory(compact: false) }
        XCTAssertTrue(recorded)
    }

    func test_SC_AC46_recorder_dayBecomesCheckDay_recordsWithoutRestart() async {
        // Given Thu 10 Jan (the day before the check day) with an unfinished task: nothing recorded;
        // When midnight passes and the evaluation for Fri 11 Jan is written; Then the card is recorded.
        let rig = rig([W.callBank], today: W.dayBeforeCheck)
        let run = startRecorder(rig)
        defer { run.cancel() }
        await settle()
        XCTAssertNil(rig.sprints.storedCardMemory)

        rig.sprints.setSchedule(W.sprint1(evaluatedThrough: W.checkDay))
        rig.day.moveTo(W.checkDay)

        let recorded = await waitUntil { rig.sprints.storedCardMemory == W.memory(compact: false) }
        XCTAssertTrue(recorded)
    }

    func test_SC_recorder_staleEvaluation_waitsForTheEvaluation() async {
        // Given today is the check day but the schedule was evaluated only through Thu 10 Jan;
        // When the recorder runs; Then nothing is recorded until the evaluation writes, then the card is recorded.
        let rig = rig([W.callBank], today: W.checkDay, evaluatedThrough: W.dayBeforeCheck)
        let run = startRecorder(rig)
        defer { run.cancel() }
        await settle()
        XCTAssertEqual(rig.sprints.cardWriteAttemptCount, 0)

        await rig.interactor.evaluateDay()

        let recorded = await waitUntil { rig.sprints.storedCardMemory == W.memory(compact: false) }
        XCTAssertTrue(recorded)
    }

    func test_SC_AC35_recorder_staleMemoryOfEndedSprint_replacedOnNewCheckDay() async {
        // Given sprint 2 is current on its check day with an unfinished task, and the stored memory is
        // sprint 1's compact card; When the recorder runs; Then it records (sprint 2, full) over sprint 1's memory.
        let task = F.with(W.callBank, membership: F.membership(F.s2Start, carried: 1))
        let rig = DayEvaluationRig(schedule: F.inSprint2(evaluatedThrough: W.sprint2CheckDay), tasks: [task],
                                   today: W.sprint2CheckDay)
        rig.sprints.setCardMemory(W.memory(compact: true))
        let run = startRecorder(rig)
        defer { run.cancel() }

        let recorded = await waitUntil { rig.sprints.storedCardMemory == W.memory(F.s2Start, compact: false) }

        XCTAssertTrue(recorded)
        XCTAssertEqual(rig.sprints.writtenCardReplacements,
                       [Replacement(expected: W.memory(compact: true), updated: W.memory(F.s2Start, compact: false), written: true)])
    }

    // MARK: Recorder: full with nothing left becomes compact (AC-44)

    func test_SC_AC44_SP_AC59_recorder_everythingHandled_recordsCompact() async throws {
        // Given a full card is recorded and "Call bank" is the only unfinished task;
        // When it is marked done (nothing left, no suggestions); Then the recorder records compact.
        let rig = rig([W.callBank], memory: W.memory(compact: false))
        let run = startRecorder(rig)
        defer { run.cancel() }
        await settle()
        XCTAssertEqual(rig.sprints.cardWriteAttemptCount, 0, "a full card with something left needs no write")

        try await rig.interactor.markDone(W.callBank.id)

        let recorded = await waitUntil { rig.sprints.storedCardMemory == W.memory(compact: true) }
        XCTAssertTrue(recorded)
        XCTAssertEqual(rig.sprints.writtenCardReplacements,
                       [Replacement(expected: W.memory(compact: false), updated: W.memory(compact: true), written: true)])
    }

    func test_SC_AC33_recorder_compactMemory_somethingArrives_writesNothing_staysCompact() async throws {
        // Given the card is compact; When a new unfinished task is added; Then nothing is written (compact never
        // returns to full; no new prompt).
        let rig = rig([W.bookDentist], memory: W.memory(compact: true))
        let run = startRecorder(rig)
        defer { run.cancel() }
        await settle()

        try await rig.tasks.insert(F.task(20, title: "Plan offsite", membership: F.membership(F.s1Start)))
        await settle()

        XCTAssertEqual(rig.sprints.cardWriteAttemptCount, 0)
        XCTAssertEqual(rig.sprints.storedCardMemory, W.memory(compact: true))
    }

    // MARK: Recorder versus the user (SC TSD 10 races)

    func test_SC_AC14_recorder_userNotNowBeatsTheRecorder_cardStaysCompact() async {
        // Given the check day with an unfinished task and no memory; When the user's "Not now" (compact) is
        // written just before the recorder's compare-and-set; Then the recorder's write is lost, the memory
        // stays compact, and the recorder never turns it back to full.
        let rig = rig([W.callBank])
        rig.sprints.interleaveBeforeNextCardReplace(W.memory(compact: true))
        let run = startRecorder(rig)
        defer { run.cancel() }

        _ = await waitUntil { !rig.sprints.cardReplacements.isEmpty }
        await settle()

        XCTAssertEqual(rig.sprints.storedCardMemory, W.memory(compact: true))
        XCTAssertEqual(rig.sprints.writtenCardReplacements, [])
        XCTAssertEqual(rig.sprints.setCardMemoryCalls, [])
    }

    func test_SC_AC14_recorder_afterNotNow_writesNothing() async throws {
        // Given the recorder recorded a full card; When the user taps "Not now"; Then the memory is compact
        // and the recorder writes nothing further.
        let rig = rig([W.callBank])
        let run = startRecorder(rig)
        defer { run.cancel() }
        _ = await waitUntil { rig.sprints.storedCardMemory == W.memory(compact: false) }

        try await rig.interactor.dismissWrapUpCard(for: F.s1Start)
        await settle()

        XCTAssertEqual(rig.sprints.storedCardMemory, W.memory(compact: true))
        XCTAssertEqual(rig.sprints.writtenCardReplacements.count, 1)
    }

    func test_SC_recorder_failedWrite_retriedOnNextEmission() async throws {
        // Given the card memory write fails once; When something changes afterwards (a task is added);
        // Then the recorder tries again and records the card.
        let rig = rig([W.callBank])
        rig.sprints.failReplaceCardMemory(with: .saveFailed)
        let run = startRecorder(rig)
        defer { run.cancel() }
        _ = await waitUntil { !rig.sprints.cardReplacements.isEmpty }
        XCTAssertNil(rig.sprints.storedCardMemory)

        rig.sprints.failReplaceCardMemory(with: nil)
        try await rig.tasks.insert(F.task(20, title: "Plan offsite", membership: F.membership(F.s1Start)))

        let recorded = await waitUntil { rig.sprints.storedCardMemory == W.memory(compact: false) }
        XCTAssertTrue(recorded)
    }

    // MARK: Recorder writes only card memory (AC-11, AC-26)

    func test_SC_AC11_AC26_recorder_neverWritesTasks_neverEndsAHeldToast() async {
        // Given a held undo toast (VoiceOver running) and the check day; When the recorder records the card;
        // Then no task is written (nothing decided for the user) and the toast stays.
        let rig = rig([W.callBank, W.fixBike])
        let (bar, window) = W.heldUndoBar(for: W.payRent)
        await rig.bars.show(bar, window: window)
        let run = startRecorder(rig)
        defer { run.cancel() }

        _ = await waitUntil { rig.sprints.storedCardMemory != nil }
        await settle()

        XCTAssertEqual(rig.tasks.calls, [])
        XCTAssertEqual(rig.tasks.nonEmptyReplaceBatches, [])
        XCTAssertEqual(rig.bars.storedBars, [bar])
        XCTAssertEqual(rig.stored(W.callBank), W.callBank)
    }

    // MARK: Recorder and a clock set back (decision 2026-12-28)

    func test_SC_recorder_clockSetBack_writesNothing_memoryKept() async {
        // Given a full card is recorded on the check day; When the clock is set back to Sat 5 Jan;
        // Then nothing is written and the memory stays full.
        let rig = rig([W.callBank], memory: W.memory(compact: false))
        let run = startRecorder(rig)
        defer { run.cancel() }
        await settle()

        rig.day.moveTo(W.setBackDay)
        await settle()

        XCTAssertEqual(rig.sprints.cardWriteAttemptCount, 0)
        XCTAssertEqual(rig.sprints.storedCardMemory, W.memory(compact: false))
    }

    // MARK: "Not now" (AC-14, AC-41, AC-48; SP AC-51)

    func test_SC_AC14_SP_AC51_notNow_recordedCard_setsCompact_withAPlainSet() async throws {
        // Given a full card is recorded on the check day; When the user taps "Not now";
        // Then the memory is set to (sprint 1, compact) with a plain set; tasks are untouched.
        let rig = rig([W.callBank], memory: W.memory(compact: false))

        try await rig.interactor.dismissWrapUpCard(for: F.s1Start)

        XCTAssertEqual(rig.sprints.setCardMemoryCalls, [W.memory(compact: true)])
        XCTAssertEqual(rig.sprints.storedCardMemory, W.memory(compact: true))
        XCTAssertEqual(rig.tasks.calls, [])
        XCTAssertEqual(rig.stored(W.callBank)?.sprintMembership, F.membership(F.s1Start))
    }

    func test_SC_AC14_notNow_cardNotYetRecorded_stillSetsCompact() async throws {
        // Given the card exists by the rule (check day, unfinished task) but was not recorded yet;
        // When the user taps "Not now"; Then the memory is set compact.
        let rig = rig([W.callBank])

        try await rig.interactor.dismissWrapUpCard(for: F.s1Start)

        XCTAssertEqual(rig.sprints.storedCardMemory, W.memory(compact: true))
    }

    func test_SC_AC48_notNow_isNotADataChange_heldToastStays() async throws {
        // Given a held undo toast (VoiceOver running); When the user taps "Not now"; Then the toast stays.
        let rig = rig([W.callBank], memory: W.memory(compact: false))
        let (bar, window) = W.heldUndoBar(for: W.payRent)
        await rig.bars.show(bar, window: window)

        try await rig.interactor.dismissWrapUpCard(for: F.s1Start)

        XCTAssertEqual(rig.bars.storedBars, [bar])
    }

    func test_SC_notNow_otherSprint_writesNothing() async throws {
        // Given sprint 1 is current; When "Not now" names the sprint starting Sun 13 Jan; Then nothing is written.
        let rig = rig([W.callBank], memory: W.memory(compact: false))

        try await rig.interactor.dismissWrapUpCard(for: F.s2Start)

        XCTAssertEqual(rig.sprints.cardWriteAttemptCount, 0)
        XCTAssertEqual(rig.sprints.storedCardMemory, W.memory(compact: false))
    }

    func test_SC_AC2_notNow_beforeCheckDay_noCard_writesNothing() async throws {
        // Given the day before the check day (no card); When "Not now" arrives; Then nothing is written.
        let rig = rig([W.callBank], today: W.dayBeforeCheck)

        try await rig.interactor.dismissWrapUpCard(for: F.s1Start)

        XCTAssertEqual(rig.sprints.cardWriteAttemptCount, 0)
        XCTAssertNil(rig.sprints.storedCardMemory)
    }

    func test_SC_AC41_notNow_afterSprintEnded_evaluatesFirst_writesNothing() async throws {
        // Given the card of sprint 1 was full on the last day and it is now Sun 13 Jan, not yet evaluated;
        // When "Not now" is tapped for sprint 1; Then the evaluation runs first (sprint 2 current) and no card
        // memory is written (the card is gone with its sprint).
        let rig = rig([W.callBank], today: F.s2Start, evaluatedThrough: W.lastDay, memory: W.memory(compact: false))

        try await rig.interactor.dismissWrapUpCard(for: F.s1Start)

        XCTAssertEqual(rig.sprints.storedSchedule?.currentSprint, F.sprint2)
        XCTAssertEqual(rig.sprints.cardWriteAttemptCount, 0)
    }

    func test_SC_notNow_saveFails_throwsSaveFailed_cardStaysFull() async {
        // Given the card memory cannot be saved; When "Not now" is tapped; Then saveFailed is thrown
        // (O-5 in My Sprint) and the memory stays full.
        let rig = rig([W.callBank], memory: W.memory(compact: false))
        rig.sprints.failSetCardMemory(with: .saveFailed)

        await assertThrowsWrapUp(PersistenceError.saveFailed) {
            try await rig.interactor.dismissWrapUpCard(for: F.s1Start)
        }

        XCTAssertEqual(rig.sprints.storedCardMemory, W.memory(compact: false))
    }
}
