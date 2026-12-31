import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+DayEvaluation (SP TSD 5.4, 9.3) with fake Managers: order, rollover, carry, expiry,
/// idempotence, compare-and-set conflicts, failures and the evaluation issue.
/// Rollover example: sprint 1 (Sun 30 Dec 2029 to Sat 12 Jan 2030) evaluated through its last day, today Sun 13 Jan.
@MainActor
final class CoreInteractorDayEvaluationTests: XCTestCase {
    private typealias F = RolloverFixtures
    private typealias T = DayEvaluationTasks

    private func rolloverRig(_ tasks: [ToDoSprint.Task], today: CalendarDay = RolloverFixtures.s2Start) -> DayEvaluationRig {
        DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: F.s1Last), tasks: tasks, today: today)
    }

    // MARK: Rollover at midnight (AC-10, AC-45)

    func test_SP_AC10_AC45_evaluate_dayAfterLastDay_nextSprintActive_writtenWithCompareAndSet() async {
        // Given sprint 1 evaluated through Sat 12 Jan; When the evaluation runs on Sun 13 Jan;
        // Then sprint 2 (Sun 13 Jan to Sat 26 Jan) is stored, previous = Sun 30 Dec, evaluatedThrough = Sun 13 Jan,
        // written once through replaceSchedule with the stored schedule as `expected`.
        let rig = rolloverRig([])

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.sprints.storedSchedule, F.inSprint2(evaluatedThrough: F.s2Start))
        XCTAssertEqual(rig.sprints.writtenReplacements.map(\.expected), [F.inSprint1(evaluatedThrough: F.s1Last)])
    }

    func test_SP_AC45_evaluate_lastDay_sprintStillActive() async {
        // Given sprint 1 evaluated through Fri 11 Jan and an open task in it;
        // When the evaluation runs on Sat 12 Jan (Day 14 of 14);
        // Then sprint 1 is still current (evaluatedThrough Sat 12 Jan) and the task is not carried.
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: F.day(2030, 1, 11)), tasks: [T.callBank], today: F.s1Last)

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.sprints.storedSchedule?.currentSprint, F.sprint1)
        XCTAssertEqual(rig.sprints.storedSchedule?.evaluatedThrough, F.s1Last)
        XCTAssertEqual(rig.stored(T.callBank), T.callBank)
    }

    // MARK: Carry (AC-40, AC-41, AC-57, AC-33)

    func test_SP_AC40_rollover_unfinishedCarried_countPlusOne() async {
        // Given open tasks in sprint 1 with counts 0 and 2; When sprint 2 begins;
        // Then both are in sprint 2 with counts 1 ("Carried once") and 3.
        let rig = rolloverRig([T.callBank, T.fixBike])

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.stored(T.callBank), F.with(T.callBank, membership: F.membership(F.s2Start, carried: 1)))
        XCTAssertEqual(rig.stored(T.fixBike), F.with(T.fixBike, membership: F.membership(F.s2Start, carried: 3)))
    }

    func test_SP_AC41_missedSprints_sprintContainingToday_carriedOnce_noTransientBar() async {
        // Given sprint 1 evaluated through Thu 3 Jan with an open task in it;
        // When the app is opened on Sun 3 Feb (sprint 2 passed unseen);
        // Then sprint 3 (Sun 27 Jan to Sat 9 Feb) is current, the task is in it carried once (count 1),
        // and no bar or toast is shown about the missed sprints.
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: F.day(2030, 1, 3)), tasks: [T.callBank], today: F.day(2030, 2, 3))

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.sprints.storedSchedule, F.inSprint3AfterMissingSprint2(evaluatedThrough: F.day(2030, 2, 3)))
        XCTAssertEqual(rig.stored(T.callBank), F.with(T.callBank, membership: F.membership(F.s3Start, carried: 1)))
        XCTAssertEqual(rig.bars.storedBars, [])
    }

    func test_SP_AC57_missedSprints_nextSectionTask_movedIn_notCarried_countKept() async {
        // Given sprint 1 had "Renew passport" (count 0) and "Fix bike" carried twice in its Next sprint section,
        // and sprint 2 passed unseen; When the app is opened on Sun 3 Feb;
        // Then both are in sprint 3, "Renew passport" is not marked carried, "Fix bike" keeps count 2.
        let fixBikeNext = F.with(T.fixBike, membership: F.membership(F.s2Start, carried: 2))
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: F.day(2030, 1, 3)), tasks: [T.renewPassport, fixBikeNext],
                                   today: F.day(2030, 2, 3))

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.stored(T.renewPassport), F.with(T.renewPassport, membership: F.membership(F.s3Start, carried: 0)))
        XCTAssertEqual(rig.stored(fixBikeNext), F.with(T.fixBike, membership: F.membership(F.s3Start, carried: 2)))
    }

    func test_SP_AC33_normalRollover_nextSprintTask_isInThisSprint_notCarried() async {
        // Given "Renew passport" in sprint 1's Next sprint section; When sprint 2 begins;
        // Then it is unchanged (membership Sun 13 Jan, count 0), now placed in This sprint.
        let rig = rolloverRig([T.renewPassport])

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.stored(T.renewPassport), T.renewPassport)
        if let stored = rig.stored(T.renewPassport) {
            XCTAssertEqual(SprintPlacementPolicy.placement(of: stored, currentSprint: F.sprint2), .thisSprint)
        }
    }

    // MARK: Left alone (AC-32, AC-15, BT AC-36)

    func test_SP_AC32_rollover_doneTaskLeavesMySprint_recordKept() async {
        // Given "Book dentist" done in sprint 1; When sprint 2 begins;
        // Then its record is unchanged and kept, and it is not in sprint 2's Done section (placement .completed).
        let rig = rolloverRig([T.bookDentist])

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.stored(T.bookDentist), T.bookDentist)
        XCTAssertEqual(SprintPlacementPolicy.placement(of: T.bookDentist, currentSprint: F.sprint2), .completed)
    }

    func test_SP_AC15_rollover_neverAddsTasks_noSprintTasksNotWritten() async {
        // Given "Water plants" in no sprint and "Pay rent" done in no sprint; When sprint 2 begins;
        // Then neither is changed nor sent to the task write (the app never adds tasks on its own).
        let rig = rolloverRig([T.waterPlants, T.payRent, T.callBank])

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.stored(T.waterPlants), T.waterPlants)
        XCTAssertEqual(rig.stored(T.payRent), T.payRent)
        let written = Set(rig.tasks.replaceBatches.flatMap(\.ids))
        XCTAssertFalse(written.contains(T.waterPlants.id))
        XCTAssertFalse(written.contains(T.payRent.id))
    }

    func test_BT_AC36_doneOutsideSprint_neverReappears_afterRollover() async {
        // Given "Pay rent" marked done while in no sprint; When sprint 2 begins;
        // Then it is still done, in no sprint, and not part of My Sprint (placement .completed).
        let rig = rolloverRig([T.payRent])

        await rig.interactor.evaluateDay()

        let stored = rig.stored(T.payRent)
        XCTAssertEqual(stored, T.payRent)
        XCTAssertEqual(stored.map { SprintPlacementPolicy.placement(of: $0, currentSprint: F.sprint2) }, .completed)
    }

    // MARK: Expiry before carry (AC-36)

    func test_SP_AC36_deadlinePassed_inSprint_expired_leavesSprint_notCarried() async {
        // Given "File taxes" (Firm, due Sat 12 Jan, carried once) in sprint 1; When the evaluation runs on Sun 13 Jan;
        // Then it is in Expired (expiredOn Sat 12 Jan), out of every sprint, still open, not carried into sprint 2.
        let rig = rolloverRig([T.fileTaxes])

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.stored(T.fileTaxes), T.fileTaxesExpired)
    }

    func test_SP_AC36_deadlineToday_staysInSprint() async {
        // Given a Soft task due Sun 13 Jan in sprint 1's Next sprint section; When the evaluation runs on Sun 13 Jan;
        // Then it is not expired (a deadline passes at the end of its day) and stays in sprint 2.
        let dueToday = F.task(8, title: "Send invoice", deadline: .soft(F.s2Start), membership: F.membership(F.s2Start))
        let rig = rolloverRig([dueToday])

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.stored(dueToday), dueToday)
    }

    // MARK: Order and idempotence (SP TSD 5.4)

    func test_SP_AC41_order_scheduleWrittenBeforeTasks() async {
        // Given a rollover with a task to carry; When the evaluation runs;
        // Then the schedule is written first, then the tasks.
        let rig = rolloverRig([T.callBank])

        await rig.interactor.evaluateDay()

        let writes = rig.log.recorded
        XCTAssertEqual(writes.first, .replaceSchedule, "writes: \(writes)")
        XCTAssertEqual(writes.last, .replaceIfUnchanged, "writes: \(writes)")
        XCTAssertEqual(rig.tasks.nonEmptyReplaceBatches.count, 1)
    }

    func test_SP_AC41_evaluation_runTwice_secondChangesNothing() async {
        // Given a rollover day with carry, expiry and untouched tasks; When the evaluation runs twice;
        // Then the second run writes nothing: no schedule write, no non-empty task batch, same stored data.
        let rig = rolloverRig([T.callBank, T.renewPassport, T.bookDentist, T.waterPlants, T.fileTaxes])
        await rig.interactor.evaluateDay()
        let scheduleAfterFirst = rig.sprints.storedSchedule
        let tasksAfterFirst = rig.tasks.storedTasks
        let scheduleWrites = rig.sprints.writtenReplacements.count
        let taskBatches = rig.tasks.nonEmptyReplaceBatches.count

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.sprints.storedSchedule, scheduleAfterFirst)
        XCTAssertEqual(rig.tasks.storedTasks, tasksAfterFirst)
        XCTAssertEqual(rig.sprints.writtenReplacements.count, scheduleWrites)
        XCTAssertEqual(rig.tasks.nonEmptyReplaceBatches.count, taskBatches)
        XCTAssertEqual(rig.stored(T.callBank)?.sprintMembership, F.membership(F.s2Start, carried: 1), "carried only once")
    }

    func test_SP_AC41_interruptedEvaluation_scheduleWrittenTasksNot_nextRunFinishes() async {
        // Given the schedule was already advanced to sprint 2 (previous Sun 30 Dec) but the task write never happened;
        // When the next evaluation runs on Mon 14 Jan;
        // Then the task still in sprint 1 is carried once into sprint 2.
        let rig = DayEvaluationRig(schedule: F.inSprint2(evaluatedThrough: F.s2Start), tasks: [T.callBank], today: F.day(2030, 1, 14))

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.stored(T.callBank), F.with(T.callBank, membership: F.membership(F.s2Start, carried: 1)))
    }

    func test_SP_TSD54_noSchedule_evaluationWritesNothing() async {
        // Given onboarding has not finished (no schedule); When the evaluation runs;
        // Then nothing is written and the tasks are unchanged.
        let rig = DayEvaluationRig(schedule: nil, tasks: [T.waterPlants], today: F.s2Start)

        await rig.interactor.evaluateDay()

        XCTAssertNil(rig.sprints.storedSchedule)
        XCTAssertEqual(rig.sprints.replaceScheduleCalls, [])
        XCTAssertEqual(rig.tasks.nonEmptyReplaceBatches, [])
    }

    // MARK: Compare-and-set: a user edit is never overwritten (SP TSD 9.3)

    func test_SP_AC41_userEditsTaskDuringEvaluation_editKept_andCarried() async {
        // Given a rollover with "Call bank" to carry;
        // When the user renames it to "Call the bank" just before the evaluation's task write;
        // Then the write skips it, the evaluation recomputes from the edited task,
        // and the stored task has the new title and is carried once (nothing lost).
        let rig = rolloverRig([T.callBank])
        let id = T.callBank.id
        rig.tasks.interleaveBeforeNextReplace { tasks in
            tasks.map { task in
                guard task.id == id else { return task }
                var edited = task
                edited.title = "Call the bank"
                return edited
            }
        }

        await rig.interactor.evaluateDay()

        var expected = F.with(T.callBank, membership: F.membership(F.s2Start, carried: 1))
        expected.title = "Call the bank"
        XCTAssertEqual(rig.stored(T.callBank), expected)
        XCTAssertGreaterThanOrEqual(rig.tasks.nonEmptyReplaceBatches.count, 2, "the skipped task must be retried")
        XCTAssertEqual(rig.tasks.nonEmptyReplaceBatches.first?.skipped, [id])
    }

    func test_SP_AC49_userSendsBackDuringEvaluation_staysInBucket_notCarriedBack() async {
        // Given a rollover with "Fix bike" (carried twice) to carry;
        // When the user sends it back to its bucket just before the evaluation's task write;
        // Then it stays in no sprint with no carried count (the evaluation never overwrites the send back).
        let rig = rolloverRig([T.fixBike])
        let id = T.fixBike.id
        rig.tasks.interleaveBeforeNextReplace { tasks in
            tasks.map { $0.id == id ? F.with($0, membership: nil) : $0 }
        }

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.stored(T.fixBike), F.with(T.fixBike, membership: nil))
    }

    func test_SP_AC10_scheduleChangedDuringEvaluation_reReadAndAdvanced_changeKept() async {
        // Given sprint 1 evaluated through Sat 12 Jan with next length 2 weeks;
        // When, just before the evaluation's schedule write, the next length is changed to 3 weeks elsewhere;
        // Then the compare-and-set loses, the evaluation re-reads, and sprint 2 is 3 weeks
        // (Sun 13 Jan to Sat 2 Feb) with next length 3 weeks: the change is not overwritten.
        let rig = rolloverRig([])
        rig.sprints.interleaveBeforeNextReplace(F.inSprint1(evaluatedThrough: F.s1Last, nextLength: F.threeWeeks))

        await rig.interactor.evaluateDay()

        let threeWeekSprint2 = Sprint(start: F.s2Start, length: F.threeWeeks, lastDay: F.day(2030, 2, 2), nextSprintStart: F.day(2030, 2, 3))
        XCTAssertEqual(rig.sprints.storedSchedule,
                       SprintSchedule(firstSprintStart: F.s1Start, currentSprint: threeWeekSprint2, nextLength: F.threeWeeks,
                                      previousSprintStart: F.s1Start, evaluatedThrough: F.s2Start))
        XCTAssertEqual(rig.sprints.replaceScheduleCalls.first?.written, false)
    }

    func test_SP_AC41_taskDeletedDuringEvaluation_notRecreated() async {
        // Given a rollover with "Call bank" to carry; When the user deletes it just before the task write;
        // Then it is not written back (a missing task is skipped).
        let rig = rolloverRig([T.callBank, T.fixBike])
        let id = T.callBank.id
        rig.tasks.interleaveBeforeNextReplace { tasks in tasks.filter { $0.id != id } }

        await rig.interactor.evaluateDay()

        XCTAssertNil(rig.stored(T.callBank))
        XCTAssertEqual(rig.stored(T.fixBike)?.sprintMembership, F.membership(F.s2Start, carried: 3))
    }

    // MARK: Failures and the evaluation issue (SP TSD 5.4 step 6, 9.2; EX AC-52)

    func test_SP_AC36_failedWriteWithExpiry_setsIssue_tasksUnchanged_laterSuccessClears() async {
        // Given a rollover where "File taxes" expires, and the task write fails;
        // When the evaluation runs; Then it does not throw, the tasks are unchanged and the issue is .tasksNotUpdated.
        // When the write works again and the evaluation runs; Then the task is expired and the issue is nil.
        let rig = rolloverRig([T.fileTaxes, T.callBank])
        rig.tasks.failReplace(with: .saveFailed)

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.day.evaluationIssue, .tasksNotUpdated)
        XCTAssertEqual(rig.stored(T.fileTaxes), T.fileTaxes)
        XCTAssertEqual(rig.stored(T.callBank), T.callBank)

        rig.tasks.failReplace(with: nil)
        await rig.interactor.evaluateDay()

        XCTAssertNil(rig.day.evaluationIssue)
        XCTAssertEqual(rig.stored(T.fileTaxes), T.fileTaxesExpired)
        XCTAssertEqual(rig.stored(T.callBank)?.sprintMembership, F.membership(F.s2Start, carried: 1))
    }

    func test_SP_AC41_failedWriteRolloverOnly_silent_noIssue() async {
        // Given a rollover with only carries (no expiry), and the task write fails;
        // When the evaluation runs; Then no issue is set (rollover-only failures stay silent) and nothing is shown.
        let rig = rolloverRig([T.callBank])
        rig.tasks.failReplace(with: .saveFailed)

        await rig.interactor.evaluateDay()

        XCTAssertFalse(rig.day.everSetAnIssue, "calls: \(rig.day.evaluationIssueCalls)")
        XCTAssertNil(rig.day.evaluationIssue)
        XCTAssertEqual(rig.bars.storedBars, [])
    }

    func test_SP_AC36_failedScheduleWrite_withPendingExpiry_setsIssue() async {
        // Given a rollover where "File taxes" would expire, and the schedule write fails;
        // When the evaluation runs; Then the issue is .tasksNotUpdated and the task is unchanged.
        let rig = rolloverRig([T.fileTaxes])
        rig.sprints.failReplaceSchedule(with: .saveFailed)

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.day.evaluationIssue, .tasksNotUpdated)
        XCTAssertEqual(rig.stored(T.fileTaxes), T.fileTaxes)
        XCTAssertEqual(rig.sprints.storedSchedule, F.inSprint1(evaluatedThrough: F.s1Last))
    }

    func test_SP_AC41_failedScheduleWrite_noExpiry_silent() async {
        // Given a rollover with no expiry pending, and the schedule write fails;
        // When the evaluation runs; Then no issue is set.
        let rig = rolloverRig([T.callBank])
        rig.sprints.failReplaceSchedule(with: .saveFailed)

        await rig.interactor.evaluateDay()

        XCTAssertFalse(rig.day.everSetAnIssue, "calls: \(rig.day.evaluationIssueCalls)")
    }

    func test_SP_AC36_runDayEvaluation_failureCarriesWhetherAnExpiryWasIncluded() async {
        // Given a failing task write; When runDayEvaluation runs with an expiry in the batch and without one;
        // Then it throws DayEvaluationFailure(underlying: .saveFailed) with includesExpiry true, then false.
        let withExpiry = rolloverRig([T.fileTaxes])
        withExpiry.tasks.failReplace(with: .saveFailed)
        do {
            try await withExpiry.interactor.runDayEvaluation()
            XCTFail("expected a failure")
        } catch let failure as DayEvaluationFailure {
            XCTAssertEqual(failure, DayEvaluationFailure(underlying: .saveFailed, includesExpiry: true))
        } catch {
            XCTFail("unexpected error \(error)")
        }

        let rolloverOnly = rolloverRig([T.callBank])
        rolloverOnly.tasks.failReplace(with: .saveFailed)
        do {
            try await rolloverOnly.interactor.runDayEvaluation()
            XCTFail("expected a failure")
        } catch let failure as DayEvaluationFailure {
            XCTAssertEqual(failure, DayEvaluationFailure(underlying: .saveFailed, includesExpiry: false))
        } catch {
            XCTFail("unexpected error \(error)")
        }
    }

    func test_SP_AC36_successfulEvaluation_clearsAnEarlierIssue() async {
        // Given an issue left from an earlier failure; When an evaluation succeeds (nothing to change);
        // Then the issue is nil.
        let rig = DayEvaluationRig(schedule: F.inSprint2(evaluatedThrough: F.s2Start), tasks: [], today: F.s2Start)
        await rig.day.setEvaluationIssue(.tasksNotUpdated)

        await rig.interactor.evaluateDay()

        XCTAssertNil(rig.day.evaluationIssue)
    }

    // MARK: Retry and dismiss (AppLaunchInteractor, EX 3.11)

    func test_SP_AC36_retryDayEvaluation_runsEvaluation_clearsIssueOnSuccess() async {
        // Given a failed evaluation with an expiry left the issue set; When the write works and "Try Again" is tapped;
        // Then the evaluation runs again: the task is expired and the issue is nil.
        let rig = rolloverRig([T.fileTaxes])
        rig.tasks.failReplace(with: .saveFailed)
        await rig.interactor.evaluateDay()
        XCTAssertEqual(rig.day.evaluationIssue, .tasksNotUpdated)
        rig.tasks.failReplace(with: nil)

        await rig.interactor.retryDayEvaluation()

        XCTAssertEqual(rig.stored(T.fileTaxes), T.fileTaxesExpired)
        XCTAssertNil(rig.day.evaluationIssue)
    }

    func test_SP_AC36_retryDayEvaluation_failsAgain_issueStays() async {
        // Given the issue is set and the write still fails; When "Try Again" is tapped;
        // Then the issue is still .tasksNotUpdated and the task unchanged.
        let rig = rolloverRig([T.fileTaxes])
        rig.tasks.failReplace(with: .saveFailed)
        await rig.interactor.evaluateDay()

        await rig.interactor.retryDayEvaluation()

        XCTAssertEqual(rig.day.evaluationIssue, .tasksNotUpdated)
        XCTAssertEqual(rig.stored(T.fileTaxes), T.fileTaxes)
    }

    func test_SP_AC36_dismissDayEvaluationIssue_clearsIssue_writesNothing_nextTriggerRetries() async {
        // Given the issue is set after a failed write; When "OK" is tapped;
        // Then the issue is nil and nothing is written. When the next trigger evaluates with the write working;
        // Then the task is expired.
        let rig = rolloverRig([T.fileTaxes])
        rig.tasks.failReplace(with: .saveFailed)
        await rig.interactor.evaluateDay()
        let batches = rig.tasks.replaceBatches.count
        let scheduleCalls = rig.sprints.replaceScheduleCalls.count

        await rig.interactor.dismissDayEvaluationIssue()

        XCTAssertNil(rig.day.evaluationIssue)
        XCTAssertEqual(rig.tasks.replaceBatches.count, batches)
        XCTAssertEqual(rig.sprints.replaceScheduleCalls.count, scheduleCalls)
        XCTAssertEqual(rig.stored(T.fileTaxes), T.fileTaxes)

        rig.tasks.failReplace(with: nil)
        await rig.interactor.evaluateDay()
        XCTAssertEqual(rig.stored(T.fileTaxes), T.fileTaxesExpired)
    }

    func test_SP_AC36_dayEvaluationIssueUpdates_followsTheDayManager() async {
        // Given the root follows the issue stream; When the issue is set and then cleared;
        // Then the stream emits nil, .tasksNotUpdated, nil.
        let rig = DayEvaluationRig(schedule: F.inSprint2(evaluatedThrough: F.s2Start), today: F.s2Start)
        let recorder = StreamRecorder(rig.interactor.dayEvaluationIssueUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        await rig.day.setEvaluationIssue(.tasksNotUpdated)
        _ = await recorder.waitForValues(2)
        await rig.day.setEvaluationIssue(nil)
        let values = await recorder.waitForValues(3)

        XCTAssertEqual(values, [nil, .tasksNotUpdated, nil])
    }

    // MARK: Clock changes (AC-42, AC-67)

    func test_SP_AC42_AC67_clockSetBack_sprintNotMovedBack_expiredTasksStay() async {
        // Given sprint 2 evaluated through Tue 15 Jan and "File taxes" already in Expired;
        // When the clock is set back to Sat 5 Jan and the evaluation runs;
        // Then the schedule is unchanged and the task stays in Expired (no task returns because of the change).
        let carried = F.with(T.callBank, membership: F.membership(F.s2Start, carried: 1))
        let rig = DayEvaluationRig(schedule: F.inSprint2(evaluatedThrough: F.day(2030, 1, 15)), tasks: [T.fileTaxesExpired, carried],
                                   today: F.day(2030, 1, 5))

        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.sprints.storedSchedule, F.inSprint2(evaluatedThrough: F.day(2030, 1, 15)))
        XCTAssertEqual(rig.stored(T.fileTaxesExpired), T.fileTaxesExpired)
        XCTAssertEqual(rig.stored(carried), carried)
    }

    func test_SP_AC42_timeZoneMovesToNextDay_evaluatedAgainstNewToday() async {
        // Given sprint 1 evaluated through Sat 12 Jan; When a time-zone change makes today Sun 13 Jan and the
        // evaluation runs; Then sprint 2 is current (evaluated against the new today).
        let rig = rolloverRig([T.callBank], today: F.s1Last)
        await rig.interactor.evaluateDay()
        XCTAssertEqual(rig.sprints.storedSchedule?.currentSprint, F.sprint1)

        rig.day.moveTo(F.s2Start)
        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.sprints.storedSchedule?.currentSprint, F.sprint2)
        XCTAssertEqual(rig.stored(T.callBank)?.sprintMembership, F.membership(F.s2Start, carried: 1))
    }

    // MARK: Never a data change (AC-61 rule used by rollover, SP TSD 5.2)

    func test_SP_AC41_evaluation_neverEndsAnUndoBar() async throws {
        // Given VoiceOver is running (an undo ends on the next data change) and "Water plants" was just deleted
        // on Sat 12 Jan, so its undo toast shows; When midnight passes and the evaluation rolls the sprint over;
        // Then the undo toast is still there.
        let rig = rolloverRig([T.callBank, T.waterPlants], today: F.s1Last)
        rig.bars.setAssistiveTechnologyRunning(true)
        try await rig.interactor.deleteTask(T.waterPlants.id)
        let barsBefore = rig.bars.storedBars
        XCTAssertEqual(barsBefore.count, 1)

        rig.day.moveTo(F.s2Start)
        await rig.interactor.evaluateDay()

        XCTAssertEqual(rig.sprints.storedSchedule?.currentSprint, F.sprint2)
        XCTAssertEqual(rig.bars.storedBars, barsBefore)
    }
}
