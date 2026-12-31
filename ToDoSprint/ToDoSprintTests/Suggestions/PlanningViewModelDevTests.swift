import Foundation
import XCTest
@testable import ToDoSprint

/// Developer checks of `PlanningViewModel` (PL TSD 8.1) over a scripted interactor.
@MainActor
final class PlanningViewModelDevTests: XCTestCase {
    private typealias F = RolloverFixtures

    func test_add_announcesOnSnapshotWithoutRow_failureShowsAlert_retryRepeats() async throws {
        let fake = DevScriptedPlanningInteractor()
        var closed = 0
        let viewModel = PlanningViewModel(interactor: fake, mode: .planNextSprint, closeFlow: { closed += 1 },
                                          locale: Locale(identifier: "en_GB"))
        let running = _Concurrency.Task { await viewModel.start() }
        defer { running.cancel() }
        let task = F.task(1, title: "Tax return", deadline: .firm(F.day(2030, 1, 16)), effort: 4)
        fake.emit(.snapshot(snapshot(suggestions: [task], hours: 0)))
        _ = await waitUntil { viewModel.target != nil }

        fake.failNext = PersistenceError.saveFailed
        await viewModel.add(task.id)
        XCTAssertNotNil(viewModel.alert)
        await viewModel.retryAfterAlert()
        XCTAssertEqual(fake.accepted, [task.id, task.id])
        XCTAssertNil(viewModel.pendingAnnouncement)

        fake.emit(.snapshot(snapshot(suggestions: [], hours: 5, handled: true)))
        _ = await waitUntil { viewModel.pendingAnnouncement != nil }
        XCTAssertEqual(viewModel.pendingAnnouncement, "Tax return, added to next sprint. Next sprint: 5 hours. Undo available.")
        guard case .loaded(let display) = viewModel.state else { return XCTFail("not loaded") }
        XCTAssertEqual(display.content, .allHandled(message: "All suggestions handled.", doneTitle: "Done"))

        fake.emit(.ended)
        _ = await waitUntil { closed == 1 }
        XCTAssertEqual(viewModel.state, .ended)
    }

    private func snapshot(suggestions: [ToDoSprint.Task], hours: Int, handled: Bool = false) -> PlanningSnapshot {
        let window = PlanningWindow(
            target: PlanningTarget(mode: .planNextSprint, plannedSprintStart: F.s2Start),
            plannedSprint: F.sprint2, firstDay: F.s2Start, lastDay: F.s2Last, slot: .nextSprint
        )
        return PlanningSnapshot(
            today: F.day(2030, 1, 10), window: window,
            suggestions: suggestions.map { PlacedTask(task: $0, placement: .none, bucketName: "Work") },
            total: EffortTotal(hours: hours, includesOpenEnded: false),
            hasHandledSuggestions: handled, hasAnyTask: true
        )
    }
}

@MainActor
private final class DevScriptedPlanningInteractor: SprintPlanningInteractor {
    private var continuation: AsyncStream<PlanningUpdate>.Continuation?
    private var buffered: [PlanningUpdate] = []
    var failNext: Error?
    private(set) var accepted: [TaskID] = []

    func emit(_ update: PlanningUpdate) {
        if let continuation { continuation.yield(update) } else { buffered.append(update) }
    }

    func planningUpdates(for mode: PlanningEntry) -> AsyncStream<PlanningUpdate> {
        let (stream, continuation) = AsyncStream<PlanningUpdate>.makeStream()
        self.continuation = continuation
        buffered.forEach { continuation.yield($0) }
        buffered = []
        return stream
    }

    func acceptSuggestion(_ taskID: TaskID, for target: PlanningTarget) async throws {
        accepted.append(taskID)
        if let error = failNext {
            failNext = nil
            throw error
        }
    }

    func skipSuggestion(_ taskID: TaskID, for target: PlanningTarget) async throws {}
}
