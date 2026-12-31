import Foundation
import XCTest
@testable import ToDoSprint

/// MySprintViewModel after a rollover (SP TSD 8.3; SP UX 3.6 "New sprint after rollover") with
/// FakeMySprintInteractor: the carried text on rows (AC-40), an empty Done section (AC-32), former Next sprint
/// tasks in This sprint (AC-33), the header on Day 1 (AC-10). Display values only. Locale en_GB.
@MainActor
final class MySprintViewModelRolloverTests: XCTestCase {
    private typealias F = RolloverFixtures
    private typealias T = DayEvaluationTasks

    private func placed(_ task: ToDoSprint.Task, _ placement: SprintPlacement, bucket: String = "Work") -> PlacedTask {
        PlacedTask(task: task, placement: placement, bucketName: bucket)
    }

    /// Sprint 1 on its last day, Sat 12 Jan: "Call bank" open (never carried), "Book dentist" done,
    /// "Renew passport" in the Next sprint section.
    private func lastDayOfSprint1() -> MySprintSnapshot {
        MySprintSnapshot(
            today: F.s1Last,
            sprint: F.sprint1,
            position: SprintPosition(dayNumber: 14, lengthInDays: 14, lastDay: F.s1Last),
            nextSprint: F.sprint2,
            thisSprintTasks: [placed(T.callBank, .thisSprint)],
            nextSprintTasks: [placed(T.renewPassport, .nextSprint)],
            doneTasks: [placed(T.bookDentist, .doneInThisSprint)],
            effort: SprintEffortSummary(done: EffortTotal(hours: 1, includesOpenEnded: false), total: EffortTotal(hours: 2, includesOpenEnded: false)),
            nextSprintEffort: EffortTotal(hours: 1, includesOpenEnded: false),
            hasPullCandidates: false
        )
    }

    /// Sprint 2 on Day 1, Sun 13 Jan, after the rollover: "Call bank" carried once, "Fix bike" carried twice,
    /// "Renew passport" moved in (not carried); Done and Next sprint empty.
    private func firstDayOfSprint2() -> MySprintSnapshot {
        let callBank = F.with(T.callBank, membership: F.membership(F.s2Start, carried: 1))
        let fixBike = F.with(T.fixBike, membership: F.membership(F.s2Start, carried: 2))
        return MySprintSnapshot(
            today: F.s2Start,
            sprint: F.sprint2,
            position: SprintPosition(dayNumber: 1, lengthInDays: 14, lastDay: F.s2Last),
            nextSprint: F.sprint3,
            thisSprintTasks: [placed(T.renewPassport, .thisSprint), placed(callBank, .thisSprint), placed(fixBike, .thisSprint, bucket: "Home")],
            nextSprintTasks: [],
            doneTasks: [],
            effort: SprintEffortSummary(done: .zero, total: EffortTotal(hours: 3, includesOpenEnded: false)),
            nextSprintEffort: .zero,
            hasPullCandidates: false
        )
    }

    private func sections(_ state: MySprintViewModel.State) -> (rows: [MySprintRowDisplay], next: NextSprintSectionDisplay?, done: [MySprintRowDisplay])? {
        guard case .loaded(let display) = state,
              case .sections(let thisSprint, let next, let done) = display.content,
              case .rows(let rows) = thisSprint
        else { return nil }
        return (rows, next, done)
    }

    func test_SP_AC40_afterRollover_rowsShowCarriedOnceAndTwoTimes_notCarriedHasNone() async {
        // Given the first snapshot of sprint 2 after a rollover; When My Sprint shows;
        // Then "Call bank" reads "Carried once", "Fix bike" "Carried 2 times", "Renew passport" has no carried text.
        let fake = FakeMySprintInteractor(snapshot: firstDayOfSprint2())
        let viewModel = MySprintViewModel(interactor: fake, locale: Fixtures.gbLocale)
        let loading = _Concurrency.Task { await viewModel.load() }
        defer { loading.cancel() }
        _ = await waitUntil { viewModel.state != .loading }

        guard let shown = sections(viewModel.state) else { return XCTFail("unexpected state \(viewModel.state)") }
        let carried = Dictionary(uniqueKeysWithValues: shown.rows.map { ($0.id, $0.row.carriedText) })
        XCTAssertEqual(carried[T.callBank.id] ?? "row missing", "Carried once")
        XCTAssertEqual(carried[T.fixBike.id] ?? "row missing", "Carried 2 times")
        XCTAssertEqual(carried[T.renewPassport.id] ?? "row missing", nil)
        XCTAssertTrue(shown.rows.allSatisfy(\.row.canMarkDone), "every This sprint row has the done button")
    }

    func test_SP_AC32_AC33_AC10_rolloverWhileOpen_doneEmpties_nextMovesIn_headerDay1() async {
        // Given My Sprint shows sprint 1's last day with a Done row and a Next sprint row;
        // When the rollover snapshot arrives;
        // Then the Done section is empty, the Next sprint section is gone, "Renew passport" is in This sprint,
        // and the header reads "Day 1 of 14, last day Sat 26 Jan".
        let fake = FakeMySprintInteractor(snapshot: lastDayOfSprint1())
        let viewModel = MySprintViewModel(interactor: fake, locale: Fixtures.gbLocale)
        let loading = _Concurrency.Task { await viewModel.load() }
        defer { loading.cancel() }
        _ = await waitUntil { viewModel.state != .loading }
        let before = sections(viewModel.state)
        XCTAssertEqual(before?.done.map(\.id), [T.bookDentist.id])
        XCTAssertNotNil(before?.next)

        fake.send(firstDayOfSprint2())
        let rolled = await waitUntil {
            guard case .loaded(let display) = viewModel.state else { return false }
            return display.header.positionText == "Day 1 of 14, last day Sat 26 Jan"
        }

        XCTAssertTrue(rolled, "state is \(viewModel.state)")
        guard let after = sections(viewModel.state) else { return XCTFail("unexpected state \(viewModel.state)") }
        XCTAssertEqual(after.done, [])
        XCTAssertNil(after.next)
        XCTAssertTrue(after.rows.contains { $0.id == T.renewPassport.id })
        XCTAssertFalse(after.rows.contains { $0.id == T.bookDentist.id })
    }
}
