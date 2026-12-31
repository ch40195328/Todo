import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+SprintCheck `sprintCheckUpdates(for:)` (SC TSD 6.7) with fake Managers: what S-03a
/// lists, its order, live updates, and `.ended`. Sprint 1 (2 weeks), check day Fri 11 Jan 2030.
@MainActor
final class CoreInteractorSprintCheckStreamTests: XCTestCase {
    typealias W = WrapUpFixtures
    typealias F = RolloverFixtures

    private func rig(_ tasks: [ToDoSprint.Task], today: CalendarDay = WrapUpFixtures.checkDay,
                     evaluatedThrough: CalendarDay? = nil) -> DayEvaluationRig {
        DayEvaluationRig(schedule: W.sprint1(evaluatedThrough: evaluatedThrough ?? today), tasks: tasks, today: today)
    }

    /// Waits until the latest emitted value satisfies `condition`; returns it.
    private func latest(_ recorder: StreamRecorder<SprintCheckUpdate>,
                        where condition: @escaping (SprintCheckUpdate) -> Bool) async -> SprintCheckUpdate? {
        _ = await waitUntil { recorder.values.last.map(condition) ?? false }
        return recorder.values.last
    }

    private func latestIDs(_ recorder: StreamRecorder<SprintCheckUpdate>, equal ids: [TaskID]) async -> [TaskID]? {
        checkItemIDs(await latest(recorder) { checkItemIDs($0) == ids })
    }

    // MARK: What is listed (AC-3, AC-31, AC-4)

    func test_SC_AC3_AC31_listsExactlyTheUndecidedTasks_withPlacementAndBucket() async {
        // Given sprint 1 on its check day holds two open Someday tasks, an open Soft task, a done task, a Next
        // sprint task, and outside the sprint an open task, an expired task and a suggestion candidate;
        // When the check subscribes; Then the snapshot is for Fri 11 Jan and sprint 1 and lists exactly the
        // three open This-sprint tasks, each `.thisSprint` with its bucket name, ordered (dated first).
        let rig = rig([W.callBank, W.fixBike, W.renewPassport, W.bookDentist, W.waterPlants,
                       W.payRent, W.submitExpenses, W.taxReturn])
        let recorder = StreamRecorder(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { recorder.cancel() }

        let first = await recorder.waitForValues(1).first

        XCTAssertEqual(first, .snapshot(SprintCheckSnapshot(
            today: W.checkDay,
            sprintStart: F.s1Start,
            items: [
                W.placed(W.renewPassport, .thisSprint),
                W.placed(W.callBank, .thisSprint),
                W.placed(W.fixBike, .thisSprint, bucket: F.home),
            ]
        )))
    }

    func test_SC_AC24_AC44_nothingUnfinished_emptySnapshot() async {
        // Given every task of sprint 1 is done; When the check subscribes (reached by reopening the card);
        // Then an empty snapshot ("Nothing left to decide."), not `.ended`.
        let rig = rig([W.bookDentist])
        let recorder = StreamRecorder(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { recorder.cancel() }

        let first = await recorder.waitForValues(1).first

        XCTAssertEqual(first, .snapshot(SprintCheckSnapshot(today: W.checkDay, sprintStart: F.s1Start, items: [])))
    }

    func test_SC_AC31_deadlinePassedBeforeCheckDay_expiredByEvaluation_notListed() async {
        // Given "File taxes" (Firm due Wed 9 Jan) sat in sprint 1, and the day evaluation for Fri 11 Jan runs;
        // When the check subscribes; Then it is not listed (it is in Expired); "Call bank" is.
        let fileTaxes = F.task(9, title: "File taxes", deadline: .firm(W.day(2030, 1, 9)), membership: F.membership(F.s1Start, carried: 1))
        let rig = rig([W.callBank, fileTaxes], today: W.checkDay, evaluatedThrough: W.day(2030, 1, 9))
        await rig.interactor.evaluateDay()
        let recorder = StreamRecorder(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { recorder.cancel() }

        let ids = await latestIDs(recorder, equal: [W.callBank.id])

        XCTAssertEqual(ids, [W.callBank.id])
        XCTAssertNotNil(rig.stored(fileTaxes)?.expiredOn)
    }

    // MARK: Order (AC-32)

    func test_SC_AC32_order_soonestFirst_firmBeforeSoft_oldestCreatedFirst_somedayLast() async {
        // Given in sprint 1: Soft due Tue 15 Jan (created 1st), Firm due Tue 15 Jan created 12th and 11th,
        // Soft due Fri 1 Feb (created 6th) and Someday (created 4th);
        // When the check lists them; Then Firm 15 Jan (11th), Firm 15 Jan (12th), Soft 15 Jan, Soft 1 Feb, Someday.
        let s1 = F.membership(F.s1Start)
        let soft15 = F.task(1, title: "Soft 15", deadline: .soft(W.day(2030, 1, 15)), membership: s1)
        let firm15Newer = F.task(12, title: "Firm 15 newer", deadline: .firm(W.day(2030, 1, 15)), membership: s1)
        let firm15Older = F.task(11, title: "Firm 15 older", deadline: .firm(W.day(2030, 1, 15)), membership: s1)
        let soft1Feb = F.task(6, title: "Soft 1 Feb", deadline: .soft(W.day(2030, 2, 1)), membership: s1)
        let someday = F.task(4, title: "Someday", membership: s1)
        let rig = rig([someday, soft1Feb, soft15, firm15Newer, firm15Older])
        let recorder = StreamRecorder(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { recorder.cancel() }

        let first = await recorder.waitForValues(1).first

        XCTAssertEqual(checkItemIDs(first), [firm15Older.id, firm15Newer.id, soft15.id, soft1Feb.id, someday.id])
    }

    // MARK: Live updates while open (AC-16, AC-17, AC-18, AC-33, AC-34, AC-42)

    func test_SC_AC16_markedDoneInMySprint_leavesTheList() async throws {
        // Given the check lists "Call bank" and "Fix bike"; When "Call bank" is marked done from My Sprint;
        // Then the check lists only "Fix bike".
        let rig = rig([W.callBank, W.fixBike])
        let recorder = StreamRecorder(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await rig.interactor.markDone(W.callBank.id)

        let ids = await latestIDs(recorder, equal: [W.fixBike.id])
        XCTAssertEqual(ids, [W.fixBike.id])
    }

    func test_SC_AC17_AC42_taskDeleted_leaves_undo_returns() async throws {
        // Given the check lists "Call bank" and "Fix bike"; When "Call bank" is deleted it leaves the list;
        // When its deletion is undone; Then it is listed again.
        let rig = rig([W.callBank, W.fixBike])
        let recorder = StreamRecorder(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await rig.interactor.deleteTask(W.callBank.id)
        let afterDelete = await latestIDs(recorder, equal: [W.fixBike.id])
        XCTAssertEqual(afterDelete, [W.fixBike.id])

        try await rig.interactor.restore(.deletedTask(W.callBank))
        let afterUndo = await latestIDs(recorder, equal: [W.callBank.id, W.fixBike.id])
        XCTAssertEqual(afterUndo, [W.callBank.id, W.fixBike.id])
    }

    func test_SC_AC17_AC42_bucketDeleted_itsTasksLeave_bucketUndo_relists() async throws {
        // Given the check lists "Call bank" (Work) and "Fix bike" (Home); When Home and its tasks are removed,
        // "Fix bike" leaves; When Home and its tasks are restored (the bucket's Undo), it is listed again.
        let rig = rig([W.callBank, W.fixBike])
        let recorder = StreamRecorder(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await rig.tasks.delete([W.fixBike.id])
        try await rig.buckets.delete(F.home.id)
        let afterDelete = await latestIDs(recorder, equal: [W.callBank.id])
        XCTAssertEqual(afterDelete, [W.callBank.id])

        try await rig.buckets.restore(F.home)
        try await rig.tasks.restore([W.fixBike])
        let afterUndo = await latestIDs(recorder, equal: [W.callBank.id, W.fixBike.id])
        XCTAssertEqual(afterUndo, [W.callBank.id, W.fixBike.id])
    }

    func test_SC_AC18_taskEdited_currentValues_andNewPosition() async throws {
        // Given the check lists "Renew passport" (Soft 1 Mar) then "Call bank" (Someday);
        // When "Call bank" is renamed "Call the bank" and gets a Firm deadline Sat 12 Jan;
        // Then it is listed first with the new title and deadline.
        let rig = rig([W.callBank, W.renewPassport])
        let recorder = StreamRecorder(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        let edited = W.with(W.with(W.callBank, title: "Call the bank"), deadline: .firm(W.lastDay))
        try await rig.tasks.update(edited)

        let update = await latest(recorder) { checkItemIDs($0) == [W.callBank.id, W.renewPassport.id] }
        guard case .snapshot(let snapshot)? = update else { return XCTFail("no snapshot: \(String(describing: update))") }
        XCTAssertEqual(snapshot.items.first?.task.title, "Call the bank")
        XCTAssertEqual(snapshot.items.first?.task.deadline, .firm(W.lastDay))
    }

    func test_SC_AC33_taskAddedWhileOpen_isListed() async throws {
        // Given the check lists "Call bank"; When a new unfinished task is added to sprint 1;
        // Then it is listed too.
        let rig = rig([W.callBank])
        let recorder = StreamRecorder(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        let added = F.task(20, title: "Plan offsite", membership: F.membership(F.s1Start))
        try await rig.tasks.insert(added)

        let ids = await latestIDs(recorder, equal: [W.callBank.id, added.id])
        XCTAssertEqual(ids, [W.callBank.id, added.id])
    }

    func test_SC_AC34_doneFromCheck_thenMarkNotDone_listedAgain() async throws {
        // Given "Call bank" was marked done in the check (it left the list);
        // When its checkmark in the Done section is tapped (mark not done); Then it is listed again.
        let rig = rig([W.callBank, W.fixBike])
        let recorder = StreamRecorder(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await rig.interactor.applyChoice(.done, to: W.callBank.id, for: F.s1Start)
        let afterDone = await latestIDs(recorder, equal: [W.fixBike.id])
        XCTAssertEqual(afterDone, [W.fixBike.id])

        try await rig.interactor.markNotDone(W.callBank.id)
        let afterUndone = await latestIDs(recorder, equal: [W.callBank.id, W.fixBike.id])
        XCTAssertEqual(afterUndone, [W.callBank.id, W.fixBike.id])
    }

    func test_SC_AC5_AC6_AC9_eachChoice_rowLeavesTheList() async throws {
        // Given the check lists three tasks; When each gets a different choice; Then each leaves and the list
        // ends empty ("Nothing left to decide.").
        let rig = rig([W.callBank, W.fixBike, W.renewPassport])
        let recorder = StreamRecorder(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await rig.interactor.applyChoice(.done, to: W.callBank.id, for: F.s1Start)
        try await rig.interactor.applyChoice(.carryToNextSprint, to: W.fixBike.id, for: F.s1Start)
        try await rig.interactor.applyChoice(.sendBackToBucket, to: W.renewPassport.id, for: F.s1Start)

        let ids = await latestIDs(recorder, equal: [])
        XCTAssertEqual(ids, [])
    }

    func test_SC_unrelatedChange_equalSnapshotDropped() async throws {
        // Given the check lists "Call bank"; When a task outside the sprint is renamed (the list is unchanged);
        // Then no new value is emitted.
        let rig = rig([W.callBank, W.payRent])
        let recorder = StreamRecorder(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await rig.tasks.update(W.with(W.payRent, title: "Pay the rent"))
        await settle()

        XCTAssertEqual(recorder.values.count, 1)
    }

    // MARK: Opening the check changes nothing (AC-11, AC-26)

    func test_SC_AC11_AC26_openCheck_noChoice_noWriteOfAnyKind() async {
        // Given the check is open on the check day with undecided tasks; When the user makes no choice;
        // Then no task is written and no card memory is written by the check.
        let rig = rig([W.callBank, W.fixBike])
        let recorder = StreamRecorder(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)
        await settle()

        XCTAssertEqual(rig.tasks.calls, [])
        XCTAssertEqual(rig.tasks.nonEmptyReplaceBatches, [])
        XCTAssertEqual(rig.sprints.cardWriteAttemptCount, 0)
    }

    // MARK: Ended (AC-35; decision 2026-12-28 on a clock set back)

    func test_SC_AC35_sprintEnds_whileOpen_emitsEnded_andFinishes() async {
        // Given the check is open on the last day Sat 12 Jan; When midnight passes and the day evaluation
        // makes sprint 2 current; Then the stream emits `.ended` and finishes.
        let rig = rig([W.callBank], today: W.lastDay)
        let watcher = StreamFinishWatcher(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { watcher.cancel() }
        _ = await waitUntil { !watcher.values.isEmpty }

        rig.day.moveTo(F.s2Start)
        await rig.interactor.evaluateDay()

        let finished = await waitUntil { watcher.finished }
        XCTAssertTrue(finished, "the stream did not finish; values: \(watcher.values)")
        XCTAssertEqual(watcher.values.last, .ended)
    }

    func test_SC_clockSetBackBeforeCheckDay_whileOpen_emitsEnded_andFinishes() async {
        // Given the check is open on the check day; When the clock is set back to Sat 5 Jan (the schedule
        // never moves back); Then the stream emits `.ended` and finishes (the sheet closes), writing nothing.
        let rig = rig([W.callBank])
        let watcher = StreamFinishWatcher(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { watcher.cancel() }
        _ = await waitUntil { !watcher.values.isEmpty }

        rig.day.moveTo(W.setBackDay)

        let finished = await waitUntil { watcher.finished }
        XCTAssertTrue(finished, "the stream did not finish; values: \(watcher.values)")
        XCTAssertEqual(watcher.values.last, .ended)
        XCTAssertEqual(rig.tasks.calls, [])
    }

    func test_SC_AC2_subscribedBeforeCheckDay_ended() async {
        // Given today is the day before the check day; When the check subscribes; Then `.ended` and finish.
        let rig = rig([W.callBank], today: W.dayBeforeCheck)
        let watcher = StreamFinishWatcher(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { watcher.cancel() }

        let finished = await waitUntil { watcher.finished }

        XCTAssertTrue(finished)
        XCTAssertEqual(watcher.values, [.ended])
    }

    func test_SC_AC35_subscribedForAnEndedSprint_ended() async {
        // Given sprint 2 is current (its check day); When a check for sprint 1 subscribes; Then `.ended` and finish.
        let rig = DayEvaluationRig(schedule: F.inSprint2(evaluatedThrough: W.sprint2CheckDay),
                                   tasks: [F.with(W.callBank, membership: F.membership(F.s2Start, carried: 1))],
                                   today: W.sprint2CheckDay)
        let watcher = StreamFinishWatcher(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { watcher.cancel() }

        let finished = await waitUntil { watcher.finished }

        XCTAssertTrue(finished)
        XCTAssertEqual(watcher.values, [.ended])
    }

    func test_SC_staleEvaluation_noSnapshotFromTheOldDay_thenSnapshot() async {
        // Given the day turned to the check day but the evaluation has not written yet (evaluated through Thu 10 Jan);
        // When the check subscribes and then the evaluation runs; Then nothing is emitted before the evaluation
        // and a snapshot for Fri 11 Jan follows it (snapshot gating, SC TSD 6.7 step 1).
        let rig = rig([W.callBank], today: W.checkDay, evaluatedThrough: W.dayBeforeCheck)
        let recorder = StreamRecorder(rig.interactor.sprintCheckUpdates(for: F.s1Start))
        defer { recorder.cancel() }
        await settle()
        XCTAssertEqual(recorder.values, [])

        await rig.interactor.evaluateDay()

        let first = await recorder.waitForValues(1).first
        XCTAssertEqual(checkItemIDs(first), [W.callBank.id])
    }
}
