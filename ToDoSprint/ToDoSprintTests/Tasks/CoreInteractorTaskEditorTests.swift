import Foundation
import XCTest
@testable import ToDoSprint

/// CoreInteractor+TaskEditor (BT TSD 5.3 "Create task", "Update task"; 7 TaskEditorInteractor) with fake
/// Managers. Today is Thu 3 Jan 2030 and now is 09:30 UTC that day, from `FakeDayManager`.
@MainActor
final class CoreInteractorTaskEditorTests: XCTestCase {

    private typealias F = TasksFixtures

    private struct Graph {
        let interactor: CoreInteractor
        let tasks: FakeTaskManager
        let buckets: StubBucketManagerForTasks
    }

    private func makeGraph(
        buckets: [Bucket] = TasksFixtures.allBuckets,
        lastUsed: BucketID? = nil,
        tasks: [ToDoSprint.Task] = []
    ) -> Graph {
        let taskManager = FakeTaskManager(tasks: tasks)
        let bucketManager = StubBucketManagerForTasks(buckets: buckets, lastUsedBucketID: lastUsed)
        let interactor = CoreInteractor(
            sprintManager: FakeSprintManager(schedule: Fixtures.scheduleSprintOne(evaluatedThrough: F.today)),
            bucketManager: bucketManager,
            taskManager: taskManager,
            dayManager: FakeDayManager(today: F.today, now: F.now)
        )
        return Graph(interactor: interactor, tasks: taskManager, buckets: bucketManager)
    }

    private func draft(
        title: String = "Call bank",
        effort: Int = 1,
        kind: DeadlineKind = .someday,
        day: CalendarDay? = nil,
        bucket: BucketID? = TasksFixtures.work.id
    ) -> TaskDraft {
        TaskDraft(title: title, effort: F.effort(effort), deadlineKind: kind, deadlineDay: day, bucketID: bucket)
    }

    /// Runs `body` and checks it throws exactly `expected`.
    private func assertThrows<E: Error & Equatable>(
        _ expected: E,
        file: StaticString = #filePath,
        line: UInt = #line,
        _ body: () async throws -> Void
    ) async {
        do {
            try await body()
            XCTFail("expected \(expected) to be thrown", file: file, line: line)
        } catch let error as E {
            XCTAssertEqual(error, expected, file: file, line: line)
        } catch {
            XCTFail("expected \(expected), got \(error)", file: file, line: line)
        }
    }

    private func validation(_ issues: TaskValidationIssue...) -> TaskValidationError {
        TaskValidationError(issues: Set(issues))
    }

    // MARK: Create, defaults (AC-6, AC-8, AC-49)

    func test_BT_AC6_createTask_titleOnly_savesEffort1_someday_inChosenBucket() async throws {
        // Given buckets Inbox, Work, Home; When a task is created with only the title "Call bank" in Work
        // (the editor's defaults: effort 1, Someday);
        // Then the returned and stored task has that title, effort 1, Someday, Work, createdAt = now.
        let graph = makeGraph()

        let created = try await graph.interactor.createTask(draft(), newBucketName: nil, origin: .myBuckets)

        XCTAssertEqual(created.title, "Call bank")
        XCTAssertEqual(created.effort, .default)
        XCTAssertEqual(created.effort.points, 1)
        XCTAssertEqual(created.deadline, .someday)
        XCTAssertEqual(created.bucketID, F.work.id)
        XCTAssertEqual(created.createdAt, F.now)
        XCTAssertEqual(graph.tasks.storedTasks, [created])
        XCTAssertEqual(graph.tasks.calls, [.insert(created.id)])
    }

    func test_BT_AC6_createTask_recordsTheBucketAsLastUsed() async throws {
        // Given last used is Inbox; When a task is created in Home; Then Home becomes the last used bucket.
        let graph = makeGraph(lastUsed: F.inbox.id)

        _ = try await graph.interactor.createTask(draft(bucket: F.home.id), newBucketName: nil, origin: .myBuckets)

        XCTAssertEqual(graph.buckets.setLastUsedCalls, [F.home.id])
        XCTAssertEqual(graph.buckets.storedLastUsedBucketID, F.home.id)
    }

    func test_BT_AC6_createTask_twoTasks_haveDistinctIds() async throws {
        // Given two creates with the same draft; Then two tasks with different ids are stored.
        let graph = makeGraph()
        let first = try await graph.interactor.createTask(draft(), newBucketName: nil, origin: .myBuckets)
        let second = try await graph.interactor.createTask(draft(), newBucketName: nil, origin: .myBuckets)
        XCTAssertNotEqual(first.id, second.id)
        XCTAssertEqual(graph.tasks.storedTasks.count, 2)
    }

    func test_BT_AC49_createTask_titleSavedTrimmed() async throws {
        // Given the title "  Call bank \n"; When created; Then the stored title is "Call bank" (inner text kept).
        let graph = makeGraph()

        let created = try await graph.interactor.createTask(draft(title: "  Call bank \n"), newBucketName: nil, origin: .myBuckets)
        let inner = try await graph.interactor.createTask(draft(title: " Call  bank "), newBucketName: nil, origin: .myBuckets)

        XCTAssertEqual(created.title, "Call bank")
        XCTAssertEqual(inner.title, "Call  bank")
        XCTAssertEqual(graph.tasks.storedTasks.map(\.title), ["Call bank", "Call  bank"])
    }

    func test_BT_AC8_createTask_chosenEffortKept() async throws {
        // Given effort 10 chosen; When created; Then the task has 10 points.
        let graph = makeGraph()
        let created = try await graph.interactor.createTask(draft(effort: 10), newBucketName: nil, origin: .myBuckets)
        XCTAssertEqual(created.effort.points, 10)
    }

    // MARK: Create, validation writes nothing (AC-7, AC-9, AC-23, AC-24)

    func test_BT_AC7_createTask_emptyOrSpacesTitle_throwsTitleEmpty_writesNothing() async {
        // Given titles "" and "   "; When created; Then TaskValidationError [.titleEmpty]; no task, no last used write.
        let graph = makeGraph()
        for title in ["", "   ", "\n\t "] {
            await assertThrows(validation(.titleEmpty)) {
                _ = try await graph.interactor.createTask(self.draft(title: title), newBucketName: nil, origin: .myBuckets)
            }
        }
        XCTAssertEqual(graph.tasks.writeCount, 0)
        XCTAssertTrue(graph.buckets.calls.isEmpty)
    }

    func test_BT_AC23_createTask_121Characters_rejected_120Accepted() async throws {
        // Given a 121-character title; Then .titleTooLong(limit: 120) and nothing written;
        // Given exactly 120 characters (with surrounding spaces); Then it is saved, trimmed.
        let graph = makeGraph()
        await assertThrows(validation(.titleTooLong(limit: 120))) {
            _ = try await graph.interactor.createTask(self.draft(title: F.title(length: 121)), newBucketName: nil, origin: .myBuckets)
        }
        XCTAssertEqual(graph.tasks.writeCount, 0)

        let created = try await graph.interactor.createTask(draft(title: " " + F.title(length: 120) + " "),
                                                             newBucketName: nil, origin: .myBuckets)
        XCTAssertEqual(created.title, F.title(length: 120))
    }

    func test_BT_AC9_createTask_firmOrSoftWithoutDate_throwsDateRequired_writesNothing() async {
        // Given Firm, then Soft, with no date; When created; Then [.deadlineDateRequired] and nothing is written.
        let graph = makeGraph()
        for kind in [DeadlineKind.firm, .soft] {
            await assertThrows(validation(.deadlineDateRequired)) {
                _ = try await graph.interactor.createTask(self.draft(kind: kind, day: nil), newBucketName: nil, origin: .myBuckets)
            }
        }
        XCTAssertEqual(graph.tasks.writeCount, 0)
        XCTAssertTrue(graph.buckets.calls.isEmpty)
    }

    func test_BT_AC9_createTask_firmWithDate_saved() async throws {
        // Given Firm due Thu 10 Jan; When created; Then the deadline is .firm(10 Jan).
        let graph = makeGraph()
        let created = try await graph.interactor.createTask(draft(kind: .firm, day: F.thu10Jan), newBucketName: nil, origin: .myBuckets)
        XCTAssertEqual(created.deadline, .firm(F.thu10Jan))
    }

    func test_BT_AC24_createTask_yesterdayRejected_todayAccepted() async throws {
        // Given today Thu 3 Jan; When Soft due Wed 2 Jan is created; Then [.deadlineDateInPast], nothing written;
        // When Soft due today is created; Then it is saved with .soft(3 Jan).
        let graph = makeGraph()
        await assertThrows(validation(.deadlineDateInPast)) {
            _ = try await graph.interactor.createTask(self.draft(kind: .soft, day: F.yesterday), newBucketName: nil, origin: .myBuckets)
        }
        XCTAssertEqual(graph.tasks.writeCount, 0)

        let created = try await graph.interactor.createTask(draft(kind: .soft, day: F.today), newBucketName: nil, origin: .myBuckets)
        XCTAssertEqual(created.deadline, .soft(F.today))
    }

    func test_BT_AC10_createTask_somedayWithLeftoverDay_storesNoDate() async throws {
        // Given Someday with a day still set in the draft (picked before switching to Someday);
        // When created; Then the deadline is .someday, with no date.
        let graph = makeGraph()
        let created = try await graph.interactor.createTask(draft(kind: .someday, day: F.thu10Jan), newBucketName: nil, origin: .myBuckets)
        XCTAssertEqual(created.deadline, .someday)
        XCTAssertNil(created.deadline.day)
        XCTAssertEqual(graph.tasks.storedTasks.first?.deadline, .someday)
    }

    // MARK: Create, bucket (AC-12)

    func test_BT_AC12_createTask_fromBucketDetail_bucketChangedBeforeSave_savedInChosenBucket() async throws {
        // Given the editor opened from Work's bucket detail and the user changed the bucket chip to Home;
        // When saved; Then the task is in Home.
        let graph = makeGraph()
        let created = try await graph.interactor.createTask(draft(bucket: F.home.id), newBucketName: nil,
                                                             origin: .bucketDetail(F.work.id))
        XCTAssertEqual(created.bucketID, F.home.id)
    }

    func test_BT_AC12_createTask_fromBucketDetail_keptBucket_savedThere() async throws {
        // Given the editor opened from Work and the chip left on Work; When saved; Then the task is in Work.
        let graph = makeGraph()
        let created = try await graph.interactor.createTask(draft(bucket: F.work.id), newBucketName: nil,
                                                             origin: .bucketDetail(F.work.id))
        XCTAssertEqual(created.bucketID, F.work.id)
    }

    func test_BT_createTask_deletedBucket_throwsBucketRequired_writesNothing() async {
        // Given a draft whose bucket was deleted meanwhile; When saved; Then [.bucketRequired] and nothing written.
        let graph = makeGraph()
        await assertThrows(validation(.bucketRequired)) {
            _ = try await graph.interactor.createTask(self.draft(bucket: F.bucketID(99)), newBucketName: nil, origin: .myBuckets)
        }
        XCTAssertEqual(graph.tasks.writeCount, 0)
    }

    // MARK: Create, failures (AC-20)

    func test_BT_AC20_createTask_insertFails_throwsSaveFailed_lastUsedUnchanged() async {
        // Given the task insert fails; When saved; Then PersistenceError.saveFailed, no task stored,
        // and the last used bucket is not written.
        let graph = makeGraph(lastUsed: F.inbox.id)
        graph.tasks.failInsert(with: .saveFailed)

        await assertThrows(PersistenceError.saveFailed) {
            _ = try await graph.interactor.createTask(self.draft(bucket: F.home.id), newBucketName: nil, origin: .myBuckets)
        }
        XCTAssertTrue(graph.tasks.storedTasks.isEmpty)
        XCTAssertTrue(graph.buckets.setLastUsedCalls.isEmpty)
        XCTAssertEqual(graph.buckets.storedLastUsedBucketID, F.inbox.id)
    }

    func test_BT_AC20_createTask_retryAfterFailure_savesOnce() async throws {
        // Given the first insert fails and the second succeeds (Try Again with the same draft);
        // Then exactly one task is stored.
        let graph = makeGraph()
        graph.tasks.failInsert(with: .saveFailed)
        await assertThrows(PersistenceError.saveFailed) {
            _ = try await graph.interactor.createTask(self.draft(), newBucketName: nil, origin: .myBuckets)
        }
        graph.tasks.failInsert(with: nil)

        _ = try await graph.interactor.createTask(draft(), newBucketName: nil, origin: .myBuckets)

        XCTAssertEqual(graph.tasks.storedTasks.count, 1)
    }

    func test_BT_createTask_lastUsedWriteFails_taskStillSaved_noError() async throws {
        // Given setting the last used bucket fails after the task insert succeeded;
        // When saved; Then no error is surfaced and the task is stored (the failure is only logged).
        let graph = makeGraph()
        graph.buckets.failSetLastUsed(with: .saveFailed)

        let created = try await graph.interactor.createTask(draft(), newBucketName: nil, origin: .myBuckets)

        XCTAssertEqual(graph.tasks.storedTasks, [created])
    }

    // MARK: Create with an inline bucket (AC-30)

    func test_BT_AC30_createTask_noBucket_createsBucketThenTaskInIt() async throws {
        // Given every bucket was deleted; When a task "Call bank" is saved with the inline bucket name "Inbox";
        // Then a bucket "Inbox" (createdAt now) is inserted first, the task is stored in it, and it is the last used bucket.
        let graph = makeGraph(buckets: [])

        let created = try await graph.interactor.createTask(draft(bucket: nil), newBucketName: "Inbox", origin: .myBuckets)

        let inserted = graph.buckets.insertedBuckets
        XCTAssertEqual(inserted.count, 1)
        XCTAssertEqual(inserted.first?.name, "Inbox")
        XCTAssertEqual(inserted.first?.createdAt, F.now)
        XCTAssertEqual(graph.buckets.storedBuckets.map(\.name), ["Inbox"])
        XCTAssertEqual(created.bucketID, inserted.first?.id)
        XCTAssertEqual(graph.tasks.storedTasks, [created])
        XCTAssertEqual(graph.buckets.storedLastUsedBucketID, inserted.first?.id)
    }

    func test_BT_AC30_createTask_inlineBucketName_isTrimmed() async throws {
        // Given no bucket and the inline name "  Home "; When saved; Then the bucket is named "Home".
        let graph = makeGraph(buckets: [])
        _ = try await graph.interactor.createTask(draft(bucket: nil), newBucketName: "  Home ", origin: .myBuckets)
        XCTAssertEqual(graph.buckets.storedBuckets.map(\.name), ["Home"])
    }

    func test_BT_AC30_createTask_invalidInlineBucketName_throwsBucketNameError_writesNothing() async {
        // Given no bucket; When the inline name is "   ", "expired" or 41 characters;
        // Then the matching BucketNameError is thrown and neither a bucket nor a task is written.
        let graph = makeGraph(buckets: [])
        let cases: [(String, BucketNameError)] = [
            ("   ", .empty),
            ("expired", .reserved),
            (String(repeating: "b", count: 41), .tooLong(limit: 40)),
        ]
        for (name, expected) in cases {
            await assertThrows(expected) {
                _ = try await graph.interactor.createTask(self.draft(bucket: nil), newBucketName: name, origin: .myBuckets)
            }
        }
        XCTAssertTrue(graph.buckets.calls.isEmpty)
        XCTAssertEqual(graph.tasks.writeCount, 0)
    }

    func test_BT_AC30_createTask_inlineBucket_invalidTitle_noBucketCreated() async {
        // Given no bucket, a valid inline name "Inbox" and a title of only spaces;
        // When saved; Then a TaskValidationError with .titleEmpty, and no bucket is created (validation before any write).
        let graph = makeGraph(buckets: [])
        do {
            _ = try await graph.interactor.createTask(draft(title: "  ", bucket: nil), newBucketName: "Inbox", origin: .myBuckets)
            XCTFail("expected a validation error")
        } catch let error as TaskValidationError {
            XCTAssertTrue(error.issues.contains(.titleEmpty))
            XCTAssertFalse(error.issues.contains(.bucketRequired), "the inline name supplies the bucket")
        } catch {
            XCTFail("unexpected \(error)")
        }
        XCTAssertTrue(graph.buckets.calls.isEmpty)
        XCTAssertEqual(graph.tasks.writeCount, 0)
    }

    func test_BT_AC30_createTask_noBucket_noInlineName_throwsBucketRequired() async {
        // Given no bucket and no inline name; When saved; Then [.bucketRequired] and nothing written.
        let graph = makeGraph(buckets: [])
        await assertThrows(validation(.bucketRequired)) {
            _ = try await graph.interactor.createTask(self.draft(bucket: nil), newBucketName: nil, origin: .myBuckets)
        }
        XCTAssertTrue(graph.buckets.calls.isEmpty)
        XCTAssertEqual(graph.tasks.writeCount, 0)
    }

    func test_BT_AC30_AC20_createTask_inlineBucket_taskInsertFails_bucketRemoved() async {
        // Given no bucket and a task insert that fails; When saved with the inline name "Inbox";
        // Then PersistenceError.saveFailed, the inserted bucket is deleted again (compensation), no task, no last used.
        let graph = makeGraph(buckets: [])
        graph.tasks.failInsert(with: .saveFailed)

        await assertThrows(PersistenceError.saveFailed) {
            _ = try await graph.interactor.createTask(self.draft(bucket: nil), newBucketName: "Inbox", origin: .myBuckets)
        }

        let insertedID = graph.buckets.insertedBuckets.first?.id
        XCTAssertNotNil(insertedID, "the bucket is inserted before the task")
        if let insertedID {
            XCTAssertTrue(graph.buckets.calls.contains(.delete(insertedID)), "the inline bucket must be removed again")
        }
        XCTAssertTrue(graph.buckets.storedBuckets.isEmpty)
        XCTAssertTrue(graph.tasks.storedTasks.isEmpty)
        XCTAssertTrue(graph.buckets.setLastUsedCalls.isEmpty)
    }

    func test_BT_AC30_AC20_createTask_inlineBucket_retryAfterCompensation_isNotADuplicate() async throws {
        // Given the first save failed and its inline bucket "Inbox" was removed again;
        // When the user taps Try Again with the same name; Then it succeeds with exactly one "Inbox" and one task.
        let graph = makeGraph(buckets: [])
        graph.tasks.failInsert(with: .saveFailed)
        await assertThrows(PersistenceError.saveFailed) {
            _ = try await graph.interactor.createTask(self.draft(bucket: nil), newBucketName: "Inbox", origin: .myBuckets)
        }
        graph.tasks.failInsert(with: nil)

        let created = try await graph.interactor.createTask(draft(bucket: nil), newBucketName: "Inbox", origin: .myBuckets)

        XCTAssertEqual(graph.buckets.storedBuckets.map(\.name), ["Inbox"])
        XCTAssertEqual(graph.tasks.storedTasks, [created])
        XCTAssertEqual(created.bucketID, graph.buckets.storedBuckets.first?.id)
    }

    func test_BT_AC30_AC20_createTask_inlineBucketInsertFails_noTaskWritten() async {
        // Given no bucket and a bucket insert that fails; When saved; Then saveFailed and no task insert is attempted.
        let graph = makeGraph(buckets: [])
        graph.buckets.failInsert(with: .saveFailed)

        await assertThrows(PersistenceError.saveFailed) {
            _ = try await graph.interactor.createTask(self.draft(bucket: nil), newBucketName: "Inbox", origin: .myBuckets)
        }
        XCTAssertEqual(graph.tasks.writeCount, 0)
        XCTAssertTrue(graph.buckets.storedBuckets.isEmpty)
    }

    // MARK: Update (AC-11, AC-13, AC-14, AC-49)

    func test_BT_AC11_updateTask_firmToSomeday_removesDate() async throws {
        // Given "Call bank", Firm due Thu 10 Jan; When saved with Someday (the old day may still be in the draft);
        // Then the deadline is .someday with no date, stored, and nothing else changed.
        let graph = makeGraph(tasks: [F.callBank])

        let updated = try await graph.interactor.updateTask(F.callBank.id,
                                                            with: draft(effort: 2, kind: .someday, day: F.thu10Jan))

        var expected = F.callBank
        expected.deadline = .someday
        XCTAssertEqual(updated, expected)
        XCTAssertEqual(graph.tasks.storedTasks, [expected])
        XCTAssertEqual(graph.tasks.calls, [.update(F.callBank.id)])
    }

    func test_BT_AC11_updateTask_softToSomeday_removesDate() async throws {
        // Given "Renew passport", Soft due Wed 16 Jan, in Home; When saved with Someday and no day; Then no date.
        let graph = makeGraph(tasks: [F.renewPassport])
        let updated = try await graph.interactor.updateTask(F.renewPassport.id,
                                                            with: draft(title: "Renew passport", effort: 3, kind: .someday,
                                                                        day: nil, bucket: F.home.id))
        XCTAssertEqual(updated.deadline, .someday)
        XCTAssertEqual(graph.tasks.storedTasks.first?.deadline, .someday)
    }

    func test_BT_AC13_updateTask_moveBucket_changesOnlyBucketID_lastUsedUnchanged() async throws {
        // Given "Call bank" in Work and last used Inbox; When its bucket is changed to Home and saved;
        // Then only bucketID changes (id, title, effort, deadline, createdAt kept) and the last used bucket is not written.
        let graph = makeGraph(lastUsed: F.inbox.id, tasks: [F.callBank])

        let updated = try await graph.interactor.updateTask(
            F.callBank.id, with: draft(effort: 2, kind: .firm, day: F.thu10Jan, bucket: F.home.id))

        var expected = F.callBank
        expected.bucketID = F.home.id
        XCTAssertEqual(updated, expected)
        XCTAssertEqual(graph.tasks.storedTasks, [expected])
        XCTAssertTrue(graph.buckets.setLastUsedCalls.isEmpty)
        XCTAssertEqual(graph.buckets.storedLastUsedBucketID, F.inbox.id)
    }

    func test_BT_AC14_updateTask_titleEffortTypeAndDate_allApplied_idAndCreatedAtKept() async throws {
        // Given "Book dentist", 1h, Someday, Home; When saved as "Book dentist for Ana", 3h, Firm due Thu 10 Jan;
        // Then every edited field is applied and stored; id, bucket and createdAt are kept.
        let graph = makeGraph(tasks: [F.bookDentist, F.callBank])

        let updated = try await graph.interactor.updateTask(
            F.bookDentist.id,
            with: draft(title: "Book dentist for Ana", effort: 3, kind: .firm, day: F.thu10Jan, bucket: F.home.id))

        // The deadline lands inside the current sprint, so the "Add to this sprint?" offer is decided and the
        // offered day is recorded in the same write (BT TSD 5.3, AC-44); every edited field is applied.
        let expected = ToDoSprint.Task(id: F.bookDentist.id, title: "Book dentist for Ana", effort: F.effort(3),
                                       deadline: .firm(F.thu10Jan), bucketID: F.home.id,
                                       ignoredSprintOfferDays: [F.thu10Jan], createdAt: F.bookDentist.createdAt)
        XCTAssertEqual(updated, expected)
        XCTAssertEqual(graph.tasks.storedTasks, [expected, F.callBank], "the other task is untouched")
    }

    func test_BT_AC14_updateTask_firmToSoftAndNewDate() async throws {
        // Given "Call bank" Firm due Thu 10 Jan; When saved as Soft due Wed 16 Jan; Then .soft(16 Jan).
        let graph = makeGraph(tasks: [F.callBank])
        let updated = try await graph.interactor.updateTask(F.callBank.id,
                                                            with: draft(effort: 2, kind: .soft, day: F.wed16Jan))
        XCTAssertEqual(updated.deadline, .soft(F.wed16Jan))
    }

    func test_BT_AC49_updateTask_titleSavedTrimmed() async throws {
        // Given a title edited to "  Call the bank  "; When saved; Then "Call the bank" is stored.
        let graph = makeGraph(tasks: [F.callBank])
        let updated = try await graph.interactor.updateTask(
            F.callBank.id, with: draft(title: "  Call the bank  ", effort: 2, kind: .firm, day: F.thu10Jan))
        XCTAssertEqual(updated.title, "Call the bank")
        XCTAssertEqual(graph.tasks.storedTasks.first?.title, "Call the bank")
    }

    // MARK: Update, validation and failures (AC-7, AC-9, AC-20, AC-24)

    func test_BT_AC7_updateTask_spacesOnlyTitle_throws_noWrite() async {
        // Given an existing task; When its title is saved as "   "; Then [.titleEmpty] and no update is written.
        let graph = makeGraph(tasks: [F.callBank])
        await assertThrows(validation(.titleEmpty)) {
            _ = try await graph.interactor.updateTask(F.callBank.id,
                                                      with: self.draft(title: "   ", effort: 2, kind: .firm, day: F.thu10Jan))
        }
        XCTAssertEqual(graph.tasks.writeCount, 0)
        XCTAssertEqual(graph.tasks.storedTasks, [F.callBank])
    }

    func test_BT_AC9_updateTask_somedayToFirmWithoutDate_throws_noWrite() async {
        // Given "Book dentist", Someday; When saved as Firm with no date; Then [.deadlineDateRequired], nothing written.
        let graph = makeGraph(tasks: [F.bookDentist])
        await assertThrows(validation(.deadlineDateRequired)) {
            _ = try await graph.interactor.updateTask(F.bookDentist.id,
                                                      with: self.draft(title: "Book dentist", kind: .firm, day: nil, bucket: F.home.id))
        }
        XCTAssertEqual(graph.tasks.storedTasks, [F.bookDentist])
        XCTAssertEqual(graph.tasks.writeCount, 0)
    }

    func test_BT_AC24_updateTask_dateBeforeToday_rejected() async {
        // Given "Call bank"; When its date is changed to Wed 2 Jan (yesterday); Then [.deadlineDateInPast], nothing written.
        let graph = makeGraph(tasks: [F.callBank])
        await assertThrows(validation(.deadlineDateInPast)) {
            _ = try await graph.interactor.updateTask(F.callBank.id,
                                                      with: self.draft(effort: 2, kind: .firm, day: F.yesterday))
        }
        XCTAssertEqual(graph.tasks.storedTasks, [F.callBank])
    }

    func test_BT_AC13_updateTask_toDeletedBucket_throwsBucketRequired_noWrite() async {
        // Given a move to a bucket that no longer exists; When saved; Then [.bucketRequired], nothing written.
        let graph = makeGraph(tasks: [F.callBank])
        await assertThrows(validation(.bucketRequired)) {
            _ = try await graph.interactor.updateTask(
                F.callBank.id, with: self.draft(effort: 2, kind: .firm, day: F.thu10Jan, bucket: F.bucketID(99)))
        }
        XCTAssertEqual(graph.tasks.storedTasks, [F.callBank])
    }

    func test_BT_AC20_updateTask_saveFails_throwsSaveFailed_storedUnchanged() async {
        // Given the update write fails; When saved; Then PersistenceError.saveFailed and the stored task is as before.
        let graph = makeGraph(tasks: [F.callBank])
        graph.tasks.failUpdate(with: .saveFailed)
        await assertThrows(PersistenceError.saveFailed) {
            _ = try await graph.interactor.updateTask(F.callBank.id, with: self.draft(title: "Call the bank", effort: 5))
        }
        XCTAssertEqual(graph.tasks.storedTasks, [F.callBank])
    }

    func test_BT_updateTask_taskGone_throwsTaskNotFound() async {
        // Given no task with that id (deleted elsewhere); When saved; Then TaskActionError.taskNotFound, nothing written.
        let graph = makeGraph(tasks: [F.callBank])
        await assertThrows(TaskActionError.taskNotFound) {
            _ = try await graph.interactor.updateTask(F.taskID(77), with: self.draft())
        }
        XCTAssertEqual(graph.tasks.writeCount, 0)
    }

    // MARK: New-task context (AC-6, AC-12, AC-30, AC-41)

    private func firstContext(_ graph: Graph, origin: TaskEditorOrigin) async -> NewTaskContext? {
        let recorder = StreamRecorder(graph.interactor.newTaskContextUpdates(origin: origin))
        defer { recorder.cancel() }
        return await recorder.waitForValues(1).first
    }

    func test_BT_AC12_newTaskContext_fromBucketDetail_defaultIsThatBucket() async {
        // Given buckets Inbox, Work, Home and last used Home; When the editor opens from Work's detail;
        // Then today, the buckets in creation order, and Work as default.
        let graph = makeGraph(lastUsed: F.home.id)
        let context = await firstContext(graph, origin: .bucketDetail(F.work.id))
        XCTAssertEqual(context, NewTaskContext(today: F.today, buckets: F.allBuckets, defaultBucketID: F.work.id))
    }

    func test_BT_AC6_newTaskContext_fromMyBuckets_lastUsedBucket() async {
        // Given last used Home; When the editor opens from My Buckets; Then Home is the default.
        let graph = makeGraph(lastUsed: F.home.id)
        let context = await firstContext(graph, origin: .myBuckets)
        XCTAssertEqual(context?.defaultBucketID, F.home.id)
    }

    func test_BT_AC6_newTaskContext_beforeAnyTask_firstBucket() async {
        // Given no task was ever created (no last used); When opened from My Buckets; Then Inbox (first) is the default.
        let graph = makeGraph(lastUsed: nil)
        let context = await firstContext(graph, origin: .myBuckets)
        XCTAssertEqual(context?.defaultBucketID, F.inbox.id)
    }

    func test_BT_AC41_newTaskContext_lastUsedDeleted_firstRemainingBucket() async {
        // Given last used Inbox was deleted and Work, Home remain; When opened from My Buckets; Then Work.
        let graph = makeGraph(buckets: [F.work, F.home], lastUsed: F.inbox.id)
        let context = await firstContext(graph, origin: .myBuckets)
        XCTAssertEqual(context?.defaultBucketID, F.work.id)
    }

    func test_BT_AC30_newTaskContext_noBuckets_defaultIsNil() async {
        // Given every bucket was deleted; When opened; Then no buckets and no default (ask inline).
        let graph = makeGraph(buckets: [])
        let context = await firstContext(graph, origin: .myBuckets)
        XCTAssertEqual(context, NewTaskContext(today: F.today, buckets: [], defaultBucketID: nil))
    }

    func test_BT_AC6_newTaskContext_afterCreatingTask_defaultIsItsBucket() async throws {
        // Given a task was just created in Home; When the editor opens again from My Buckets; Then Home is the default.
        let graph = makeGraph(lastUsed: F.inbox.id)
        _ = try await graph.interactor.createTask(draft(bucket: F.home.id), newBucketName: nil, origin: .myBuckets)
        let context = await firstContext(graph, origin: .myBuckets)
        XCTAssertEqual(context?.defaultBucketID, F.home.id)
    }

    func test_BT_AC30_newTaskContext_reemitsWhenABucketIsCreated() async throws {
        // Given the editor is open with no bucket; When a bucket "Work" is created elsewhere;
        // Then a new context follows with that bucket as the default.
        let graph = makeGraph(buckets: [])
        let recorder = StreamRecorder(graph.interactor.newTaskContextUpdates(origin: .myBuckets))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await graph.buckets.insert(F.work)
        let values = await recorder.waitForValues(2)

        XCTAssertEqual(values.first?.defaultBucketID, nil)
        XCTAssertEqual(values.last, NewTaskContext(today: F.today, buckets: [F.work], defaultBucketID: F.work.id))
    }

    // MARK: Edit snapshot

    func test_BT_AC14_taskEditorSnapshot_savedTaskWithBucketName() async {
        // Given "Call bank" in Work; When its editor subscribes; Then today, the task with "Work", and the buckets.
        let graph = makeGraph(tasks: [F.callBank, F.bookDentist])
        let recorder = StreamRecorder(graph.interactor.taskEditorUpdates(for: F.callBank.id))
        defer { recorder.cancel() }

        let first = await recorder.waitForValues(1).first

        XCTAssertEqual(first, .some(TaskEditorSnapshot(today: F.today,
                                                       placedTask: PlacedTask(task: F.callBank, bucketName: "Work"),
                                                       buckets: F.allBuckets)))
    }

    func test_BT_taskEditorSnapshot_unknownTask_isNil() async {
        // Given no task with that id; When the editor subscribes; Then nil (the sheet closes).
        let graph = makeGraph(tasks: [F.callBank])
        let recorder = StreamRecorder(graph.interactor.taskEditorUpdates(for: F.taskID(77)))
        defer { recorder.cancel() }
        let first = await recorder.waitForValues(1).first
        XCTAssertEqual(first, .some(nil))
    }

    func test_BT_taskEditorSnapshot_taskDeletedElsewhere_emitsNil() async throws {
        // Given the editor of "Call bank" is subscribed; When the task is deleted elsewhere; Then nil follows.
        let graph = makeGraph(tasks: [F.callBank])
        let recorder = StreamRecorder(graph.interactor.taskEditorUpdates(for: F.callBank.id))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        try await graph.tasks.delete([F.callBank.id])
        let values = await recorder.waitForValues(2)

        XCTAssertEqual(values.count, 2)
        XCTAssertEqual(values.last, .some(nil))
    }

    func test_BT_AC13_taskEditorSnapshot_afterMove_showsNewBucketName() async throws {
        // Given the editor of "Call bank" (Work) is subscribed; When the task is moved to Home;
        // Then a new snapshot follows with bucketName "Home".
        let graph = makeGraph(tasks: [F.callBank])
        let recorder = StreamRecorder(graph.interactor.taskEditorUpdates(for: F.callBank.id))
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        _ = try await graph.interactor.updateTask(F.callBank.id,
                                                  with: draft(effort: 2, kind: .firm, day: F.thu10Jan, bucket: F.home.id))
        let values = await recorder.waitForValues(2)

        XCTAssertEqual(values.last??.placedTask.bucketName, "Home")
        XCTAssertEqual(values.last??.placedTask.task.bucketID, F.home.id)
    }
}
