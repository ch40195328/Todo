import Foundation
import XCTest
@testable import ToDoSprint

/// Triggers and snapshot gating of the day evaluation (SP TSD 5.3, 5.4): launch, foreground, midnight while
/// open, and My Sprint / picker snapshots published only from a schedule with `evaluatedThrough >= today`.
@MainActor
final class CoreInteractorDayEvaluationStreamsTests: XCTestCase {
    private typealias F = RolloverFixtures
    private typealias T = DayEvaluationTasks

    private var tasksToCancel: [_Concurrency.Task<Void, Never>] = []

    override func tearDown() async throws {
        for task in tasksToCancel { task.cancel() }
        tasksToCancel = []
        try await super.tearDown()
    }

    /// Runs `observeDayChanges()` until the test ends; waits until it follows the day.
    private func observeDays(_ rig: DayEvaluationRig) async {
        let interactor = rig.interactor
        tasksToCancel.append(_Concurrency.Task { await interactor.observeDayChanges() })
        let following = await waitUntil { rig.day.daySubscriberCount >= 1 }
        XCTAssertTrue(following, "observeDayChanges() does not follow dayUpdates()")
    }

    /// No snapshot shows a day after its sprint's last day (the stale sprint is never published).
    private func assertNoStaleSnapshot(_ snapshots: [MySprintSnapshot], file: StaticString = #filePath, line: UInt = #line) {
        for snapshot in snapshots {
            XCTAssertLessThanOrEqual(snapshot.today, snapshot.sprint.lastDay,
                                     "stale snapshot: today \(snapshot.today), sprint \(snapshot.sprint)", file: file, line: line)
        }
    }

    // MARK: Launch (AC-41) and triggers (AC-54, AC-55)

    func test_SP_AC41_prepareForLaunch_laterDay_evaluates_noScreenAboutMissedSprints() async throws {
        // Given sprint 1 last evaluated on Thu 3 Jan with "Call bank" in it; When the app launches on Sun 3 Feb;
        // Then preparing the launch runs the evaluation: sprint 3 is current, the task is carried once, no bar shows.
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: F.day(2030, 1, 3)), tasks: [T.callBank], today: F.day(2030, 2, 3))

        try await rig.interactor.prepareForLaunch()

        XCTAssertEqual(rig.sprints.storedSchedule, F.inSprint3AfterMissingSprint2(evaluatedThrough: F.day(2030, 2, 3)))
        XCTAssertEqual(rig.stored(T.callBank)?.sprintMembership, F.membership(F.s3Start, carried: 1))
        XCTAssertEqual(rig.bars.storedBars, [])
    }

    func test_SP_AC55_midnightWhileOpen_dayEmission_runsEvaluation() async {
        // Given the app is open on Sat 12 Jan and follows the day; When local midnight passes (Sun 13 Jan emitted);
        // Then the evaluation runs on its own: sprint 2 is stored and "Call bank" is carried.
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: F.s1Last), tasks: [T.callBank], today: F.s1Last)
        await observeDays(rig)

        rig.day.moveTo(F.s2Start)
        let rolled = await waitUntil { rig.sprints.storedSchedule?.currentSprint == F.sprint2 }
        let carried = await waitUntil { rig.stored(T.callBank)?.sprintMembership == F.membership(F.s2Start, carried: 1) }

        XCTAssertTrue(rolled, "schedule: \(String(describing: rig.sprints.storedSchedule))")
        XCTAssertTrue(carried, "task: \(String(describing: rig.stored(T.callBank)))")
    }

    func test_SP_AC54_returnFromBackground_acrossSeveralMidnights_evaluatedAsIfOpened() async {
        // Given the app went to the background on Sat 12 Jan; When it becomes active on Sun 3 Feb
        // (the DayManager re-reads the clock and emits the new day);
        // Then the foreground is forwarded to the DayManager and sprint 3 is current with the task carried once.
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: F.s1Last), tasks: [T.callBank], today: F.s1Last)
        await observeDays(rig)

        await rig.interactor.appDidBecomeActive()
        rig.day.moveTo(F.day(2030, 2, 3))
        let rolled = await waitUntil { rig.sprints.storedSchedule?.currentSprint == F.sprint3 }
        let carried = await waitUntil { rig.stored(T.callBank)?.sprintMembership == F.membership(F.s3Start, carried: 1) }

        XCTAssertEqual(rig.day.appDidBecomeActiveCount, 1)
        XCTAssertTrue(rolled)
        XCTAssertTrue(carried)
    }

    // MARK: My Sprint gating (SP TSD 5.4) and the new sprint (AC-10, AC-32, AC-40, AC-55)

    func test_SP_AC10_mySprint_staleSchedule_notPublished_untilEvaluated() async {
        // Given sprint 1 evaluated through Sat 12 Jan and today Sun 13 Jan (evaluation not yet run);
        // When My Sprint subscribes; Then no snapshot is published.
        // When the evaluation runs; Then the snapshot shows sprint 2 on Day 1 of 14: "Call bank" carried once
        // and "Renew passport" in This sprint, Done empty, Next sprint empty.
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: F.s1Last),
                                   tasks: [T.callBank, T.renewPassport, T.bookDentist], today: F.s2Start)
        let recorder = StreamRecorder(rig.interactor.mySprintUpdates())
        defer { recorder.cancel() }

        let early = await recorder.waitForValues(1, timeout: .milliseconds(300))
        XCTAssertEqual(early, [], "a snapshot from an unevaluated schedule was published")

        await rig.interactor.evaluateDay()
        let snapshots = await recorder.waitForValues(1)

        guard let snapshot = snapshots.last else { return XCTFail("no snapshot after the evaluation") }
        assertNoStaleSnapshot(snapshots)
        XCTAssertEqual(snapshot.sprint, F.sprint2)
        XCTAssertEqual(snapshot.position, SprintPosition(dayNumber: 1, lengthInDays: 14, lastDay: F.s2Last))
        XCTAssertEqual(Set(snapshot.thisSprintTasks.map(\.task.id)), [T.callBank.id, T.renewPassport.id])
        XCTAssertEqual(snapshot.thisSprintTasks.first { $0.task.id == T.callBank.id }?.task.sprintMembership?.carriedCount, 1)
        XCTAssertEqual(snapshot.thisSprintTasks.first { $0.task.id == T.renewPassport.id }?.task.sprintMembership?.carriedCount, 0)
        XCTAssertEqual(snapshot.doneTasks, [])
        XCTAssertEqual(snapshot.nextSprintTasks, [])
    }

    func test_SP_AC55_AC32_mySprintOpenAtMidnight_showsNewSprint_doneCleared_expiredGone() async {
        // Given My Sprint is open on Sat 12 Jan (Day 14 of 14) with "Call bank", "File taxes" (due today) and
        // "Book dentist" done, and the app follows the day;
        // When local midnight passes; Then a snapshot for sprint 2 follows with no write by the user:
        // "Call bank" carried, "File taxes" gone (Expired), Done empty; no snapshot showed sprint 1 on Sun 13 Jan.
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: F.s1Last),
                                   tasks: [T.callBank, T.fileTaxes, T.bookDentist], today: F.s1Last)
        await observeDays(rig)
        let recorder = StreamRecorder(rig.interactor.mySprintUpdates())
        defer { recorder.cancel() }
        let first = await recorder.waitForValues(1)
        XCTAssertEqual(first.first?.sprint, F.sprint1)
        XCTAssertEqual(first.first?.doneTasks.map(\.task.id), [T.bookDentist.id])

        rig.day.moveTo(F.s2Start)
        let arrived = await waitUntil {
            recorder.values.last.map { $0.sprint == F.sprint2 && $0.thisSprintTasks.map(\.task.id) == [T.callBank.id] } ?? false
        }

        XCTAssertTrue(arrived, "last snapshot: \(String(describing: recorder.values.last))")
        assertNoStaleSnapshot(recorder.values)
        let last = recorder.values.last
        XCTAssertEqual(last?.doneTasks, [])
        XCTAssertEqual(last?.thisSprintTasks.first?.task.sprintMembership, F.membership(F.s2Start, carried: 1))
        XCTAssertEqual(last?.position.dayNumber, 1)
    }

    func test_SP_AC67_clockSetBack_snapshotStillPublished_headerDay1_sameSprint() async {
        // Given sprint 2 evaluated through Tue 15 Jan; When the clock reads Sat 5 Jan and My Sprint subscribes;
        // Then a snapshot is published (evaluatedThrough >= today) for sprint 2 on Day 1 of 14, last day Sat 26 Jan.
        let rig = DayEvaluationRig(schedule: F.inSprint2(evaluatedThrough: F.day(2030, 1, 15)), tasks: [], today: F.day(2030, 1, 5))
        let recorder = StreamRecorder(rig.interactor.mySprintUpdates())
        defer { recorder.cancel() }

        await rig.interactor.evaluateDay()
        let snapshots = await recorder.waitForValues(1)

        XCTAssertEqual(snapshots.last?.sprint, F.sprint2)
        XCTAssertEqual(snapshots.last?.position, SprintPosition(dayNumber: 1, lengthInDays: 14, lastDay: F.s2Last))
    }

    // MARK: Picker gating (SP TSD 5.4)

    func test_SP_AC10_picker_staleSchedule_notPublished_untilEvaluated() async {
        // Given sprint 1 evaluated through Sat 12 Jan and today Sun 13 Jan; When the picker subscribes;
        // Then nothing is published. When the evaluation runs; Then the candidates are published
        // ("Water plants" in no sprint; "Call bank", now carried into sprint 2, is not a candidate).
        let rig = DayEvaluationRig(schedule: F.inSprint1(evaluatedThrough: F.s1Last), tasks: [T.callBank, T.waterPlants], today: F.s2Start)
        let recorder = StreamRecorder(rig.interactor.pullCandidateUpdates())
        defer { recorder.cancel() }

        let early = await recorder.waitForValues(1, timeout: .milliseconds(300))
        XCTAssertEqual(early, [], "candidates from an unevaluated schedule were published")

        await rig.interactor.evaluateDay()
        let values = await recorder.waitForValues(1)

        let ids = values.last?.sections.flatMap { $0.tasks.map(\.task.id) }
        XCTAssertEqual(ids, [T.waterPlants.id])
    }
}
