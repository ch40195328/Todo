import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+TaskEditor for expired tasks (S-12; EX TSD 5.8; BT TSD 5.3 "Update task" step 3,
/// 7 `TaskEditorSnapshot.isExpired` / `overdue`) with fake Managers. Today is Wed 9 Jan 2030.
@MainActor
final class CoreInteractorTaskEditorExpiredTests: XCTestCase {

    private typealias X = ExpiredFixtures
    private typealias F = TasksFixtures

    private func draft(
        title: String,
        effort: Int,
        kind: DeadlineKind,
        day: CalendarDay?,
        bucket: BucketID?
    ) -> TaskDraft {
        TaskDraft(title: title, effort: F.effort(effort), deadlineKind: kind, deadlineDay: day, bucketID: bucket)
    }

    /// The draft S-12 sends for Submit expenses: the typed title and effort, the saved deadline and bucket.
    private func savedDraft(title: String, effort: Int) -> TaskDraft {
        draft(title: title, effort: effort, kind: .firm, day: X.mon7Jan, bucket: F.work.id)
    }

    // MARK: The editor snapshot (AC-48, AC-6)

    func test_EX_AC48_editorSnapshot_ofAnExpiredTask_isExpired_withTheOverdueAge() async {
        // Given Submit expenses (due Mon 7 Jan) is in Expired; When its editor follows it;
        // Then the snapshot says isExpired with overdue 2 days, placement .none, bucket Work.
        let graph = X.makeGraph(tasks: [X.submitExpenses])
        let recorder = StreamRecorder(graph.interactor.taskEditorUpdates(for: X.submitExpenses.id))
        defer { recorder.cancel() }

        let value = await recorder.waitForValues(1).last ?? nil

        XCTAssertEqual(value?.isExpired, true)
        XCTAssertEqual(value?.overdue, .days(2))
        XCTAssertEqual(value?.placedTask, PlacedTask(task: X.submitExpenses, placement: .none, bucketName: "Work"))
    }

    func test_EX_editorSnapshot_ofAnOpenTask_isNotExpired_noOverdue() async {
        // Given Call dentist is open and due tomorrow; Then isExpired is false and overdue nil.
        let graph = X.makeGraph(tasks: [X.callDentist])
        let recorder = StreamRecorder(graph.interactor.taskEditorUpdates(for: X.callDentist.id))
        defer { recorder.cancel() }

        let value = await recorder.waitForValues(1).last ?? nil

        XCTAssertEqual(value?.isExpired, false)
        XCTAssertNil(value?.overdue)
    }

    func test_EX_AC48_BT_AC48_editorSnapshot_becomesExpired_whenTheTaskMovesIntoExpiredWhileOpen() async {
        // Given Call dentist's editor is open on Thu 10 Jan;
        // When midnight passes and the evaluation writes it into Expired (expiredOn Thu 10 Jan, today Fri 11 Jan);
        // Then the editor stream emits isExpired true with overdue 1 day.
        let graph = X.makeGraph(tasks: [X.callDentist], schedule: Fixtures.scheduleSprintOne(evaluatedThrough: X.tomorrow), today: X.tomorrow)
        let recorder = StreamRecorder(graph.interactor.taskEditorUpdates(for: X.callDentist.id))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)
        var dentistExpired = X.callDentist
        dentistExpired.expiredOn = X.tomorrow

        graph.passMidnight(to: Fixtures.day(2030, 1, 11))
        graph.tasks.setTasks([dentistExpired])

        _ = await waitUntil { (recorder.values.last ?? nil)?.isExpired == true && (recorder.values.last ?? nil)?.today == Fixtures.day(2030, 1, 11) }
        let value = recorder.values.last ?? nil
        XCTAssertEqual(value?.isExpired, true)
        XCTAssertEqual(value?.overdue, .days(1))
    }

    func test_EX_AC51_editorSnapshot_afterAClockSetBack_overdueNotCounted_stillExpired() async {
        // Given Submit expenses (due Mon 7 Jan) is in Expired and today is set back to Sat 5 Jan;
        // Then the editor snapshot still says isExpired, with overdue .notCounted.
        let graph = X.makeGraph(tasks: [X.submitExpenses], today: Fixtures.day(2030, 1, 5))
        let recorder = StreamRecorder(graph.interactor.taskEditorUpdates(for: X.submitExpenses.id))
        defer { recorder.cancel() }

        let value = await recorder.waitForValues(1).last ?? nil

        XCTAssertEqual(value?.isExpired, true)
        XCTAssertEqual(value?.overdue, .notCounted)
    }

    // MARK: Saving an expired task: title and effort only (AC-39, AC-40)

    func test_EX_AC39_updateExpiredTask_savesTheTrimmedTitleAndEffort_staysExpired_deadlineUnchanged() async throws {
        // Given Submit expenses (2h, Firm Mon 7 Jan, Work) is in Expired;
        // When it is saved with title "  Submit May expenses " and effort 4;
        // Then the stored task has the trimmed title and 4h, and is otherwise unchanged: still in Expired
        // (expiredOn Mon 7 Jan), deadline Firm Mon 7 Jan, bucket Work; one write; no offer or other bar.
        let graph = X.makeGraph(tasks: [X.submitExpenses])

        let saved = try await graph.interactor.updateTask(X.submitExpenses.id, with: savedDraft(title: "  Submit May expenses ", effort: 4))

        var expected = X.submitExpenses
        expected.title = "Submit May expenses"
        expected.effort = F.effort(4)
        XCTAssertEqual(saved, expected)
        XCTAssertEqual(graph.tasks.storedTask(X.submitExpenses.id), expected)
        XCTAssertEqual(graph.tasks.userWriteCalls, [.update(X.submitExpenses.id)])
        XCTAssertEqual(graph.bars.storedBars, [])
    }

    func test_EX_AC40_updateExpiredTask_ignoresTheDraftsDeadlineAndBucket() async throws {
        // Given Submit expenses is in Expired;
        // When the draft also carries a different deadline (Soft Thu 10 Jan, inside the sprint) and bucket (Home);
        // Then only title and effort are applied: deadline stays Firm Mon 7 Jan, bucket Work, still in Expired,
        // and no "Add to this sprint?" offer is raised.
        let graph = X.makeGraph(tasks: [X.submitExpenses])

        _ = try await graph.interactor.updateTask(
            X.submitExpenses.id,
            with: draft(title: "Submit expenses", effort: 3, kind: .soft, day: X.tomorrow, bucket: F.home.id)
        )

        let stored = graph.tasks.storedTask(X.submitExpenses.id)
        XCTAssertEqual(stored?.deadline, .firm(X.mon7Jan))
        XCTAssertEqual(stored?.bucketID, F.work.id)
        XCTAssertEqual(stored?.expiredOn, X.mon7Jan)
        XCTAssertEqual(stored?.effort, F.effort(3))
        XCTAssertEqual(stored?.ignoredSprintOfferDays, [])
        XCTAssertEqual(graph.bars.storedBars, [])
    }

    func test_EX_AC39_updateExpiredTask_withItsPassedDeadlineInTheDraft_isNotRejectedAsPast() async throws {
        // Given Submit expenses is in Expired and the draft carries its saved (passed) deadline Mon 7 Jan;
        // When saved; Then the save succeeds (the past deadline is ignored, not validated).
        let graph = X.makeGraph(tasks: [X.submitExpenses])

        let saved = try await graph.interactor.updateTask(X.submitExpenses.id, with: savedDraft(title: "Expenses", effort: 2))

        XCTAssertEqual(saved.title, "Expenses")
        XCTAssertEqual(graph.tasks.storedTask(X.submitExpenses.id)?.title, "Expenses")
    }

    func test_EX_AC39_updateExpiredTask_emptyOrSpacesOnlyTitle_rejected_noWrite() async {
        // Given Submit expenses is in Expired; When saved with "" or "   " as title;
        // Then TaskValidationError [.titleEmpty] is thrown and nothing is written.
        let graph = X.makeGraph(tasks: [X.submitExpenses])

        for title in ["", "   ", " \n "] {
            await assertThrowsForExpired(TaskValidationError(issues: [.titleEmpty])) {
                _ = try await graph.interactor.updateTask(X.submitExpenses.id, with: self.savedDraft(title: title, effort: 2))
            }
        }

        XCTAssertEqual(graph.tasks.userWriteCalls, [])
        XCTAssertEqual(graph.tasks.storedTasks, [X.submitExpenses])
    }

    func test_EX_AC39_updateExpiredTask_titleOver120AfterTrimming_rejected_noWrite() async {
        // Given Submit expenses is in Expired; When saved with 121 characters (surrounded by spaces);
        // Then TaskValidationError [.titleTooLong(120)] is thrown and nothing is written; 120 is accepted.
        let graph = X.makeGraph(tasks: [X.submitExpenses])

        await assertThrowsForExpired(TaskValidationError(issues: [.titleTooLong(limit: 120)])) {
            _ = try await graph.interactor.updateTask(X.submitExpenses.id,
                                                      with: self.savedDraft(title: "  " + F.title(length: 121) + "  ", effort: 2))
        }
        XCTAssertEqual(graph.tasks.userWriteCalls, [])

        let saved = try? await graph.interactor.updateTask(X.submitExpenses.id, with: savedDraft(title: F.title(length: 120), effort: 2))
        XCTAssertEqual(saved?.title, F.title(length: 120))
        XCTAssertEqual(saved?.expiredOn, X.mon7Jan)
    }

    func test_EX_AC20_updateExpiredTask_writeFails_taskUnchanged() async {
        // Given the write fails; When an expired task's title is saved;
        // Then PersistenceError.saveFailed is thrown and the task is unchanged in Expired.
        let graph = X.makeGraph(tasks: [X.submitExpenses])
        graph.tasks.failUpdate(with: .saveFailed)

        await assertThrowsForExpired(PersistenceError.saveFailed) {
            _ = try await graph.interactor.updateTask(X.submitExpenses.id, with: self.savedDraft(title: "New", effort: 5))
        }

        XCTAssertEqual(graph.tasks.storedTasks, [X.submitExpenses])
    }

    func test_EX_AC30_AC40_addToSprint_ofAnExpiredTask_isRejected_noWrite() async {
        // Given Submit expenses is in Expired; When addToSprint is called anyway (no screen offers it);
        // Then TaskActionError.expiredCannotBePulled is thrown and nothing is written.
        let graph = X.makeGraph(tasks: [X.submitExpenses])

        await assertThrowsForExpired(TaskActionError.expiredCannotBePulled) {
            try await graph.interactor.addToSprint(X.submitExpenses.id, slot: .thisSprint)
        }

        XCTAssertEqual(graph.tasks.userWriteCalls, [])
        XCTAssertEqual(graph.tasks.storedTasks, [X.submitExpenses])
    }
}
