import Foundation
import Observation

/// S-02. TSD SP 8.3 (no Sprint settings yet). The card and More menu intents: `+WrapUp`.
@MainActor
@Observable
final class MySprintViewModel {
    enum State: Equatable {
        case loading
        case loaded(MySprintDisplay)
    }

    private(set) var state: State = .loading
    /// The sheet; the View builds it through the builder closures.
    var presented: MySprintSheet? = nil
    /// A row's done button is disabled until its call returns (DS-3).
    private(set) var inFlight: Set<TaskID> = []
    /// O-5 action variant "Nothing was changed. Try again." with "Try Again" repeating the call.
    private(set) var alert: SaveErrorAlert? = nil
    /// VoiceOver announcement after a row leaves its section by the user's action (SP UX 3.3 to 3.5):
    /// "Call bank, marked done", "Call bank, marked not done", "Call bank, sent back to Work".
    private(set) var announcement: MySprintAnnouncement? = nil

    /// The latest snapshot: where each row is, its title and bucket, the card and the planning entry.
    @ObservationIgnored private(set) var snapshot: MySprintSnapshot?
    /// The call "Try Again" repeats.
    @ObservationIgnored private var retry: (@MainActor () async -> Void)?

    private let interactor: any MySprintInteractor

    /// `locale` formats the dates; tests pass en_GB.
    private let locale: Locale

    init(interactor: any MySprintInteractor, locale: Locale = .autoupdatingCurrent) {
        self.interactor = interactor
        self.locale = locale
    }

    /// Follows `mySprintUpdates()` and maps each snapshot to `MySprintDisplay`.
    func load() async {
        for await snapshot in interactor.mySprintUpdates() {
            self.snapshot = snapshot
            let display = MySprintDisplayMapper.display(for: snapshot, locale: locale)
            if state != .loaded(display) {
                state = .loaded(display)
            }
        }
    }

    // MARK: - Intents (TSD SP 8.3)

    /// This sprint row: `markDone`; Done row: `markNotDone` (AC-24, AC-31). Next sprint rows: nothing (AC-52).
    func toggleDone(_ taskID: TaskID) async {
        guard !inFlight.contains(taskID), let snapshot else { return }
        if let placed = snapshot.thisSprintTasks.first(where: { $0.task.id == taskID }) {
            await run(taskID, announcing: Self.markedDoneText(placed)) { try await $0.markDone(taskID) }
        } else if let placed = snapshot.doneTasks.first(where: { $0.task.id == taskID }) {
            await run(taskID, announcing: Self.markedNotDoneText(placed)) { try await $0.markNotDone(taskID) }
        }
    }

    /// Row tap: S-05 edit; changes nothing (AC-31, BT AC-46).
    func openTask(_ taskID: TaskID) {
        presented = .editTask(taskID)
    }

    /// This sprint and Next sprint rows only (AC-25, AC-65); no toast (AC-64).
    func sendBack(_ taskID: TaskID) async {
        guard let placed = snapshot.flatMap({ Self.sprintRow(taskID, in: $0) }) else { return }
        await run(taskID, announcing: Self.sentBackText(placed)) { try await $0.sendBackToBucket(taskID) }
    }

    /// No question; the undo toast follows (AC-35).
    func delete(_ taskID: TaskID) async {
        await run(taskID, announcing: nil) { try await $0.deleteTask(taskID) }
    }

    /// "+" and "New task": S-05 new, origin `.mySprint`.
    func newTask() {
        presented = .newTask
    }

    /// "Add existing tasks": S-04.
    func addExisting() {
        presented = .addTasks
    }

    /// "Try Again" on O-5: repeats the failed call.
    func retryAfterAlert() async {
        alert = nil
        let call = retry
        retry = nil
        await call?()
    }

    /// "OK" on O-5.
    func dismissAlert() {
        alert = nil
        retry = nil
    }

    /// "Not now" (SC TSD 9.1): `dismissWrapUpCard(for:)`; on `PersistenceError` O-5 with retry and the
    /// card stays full; other errors are silent. Not a data change.
    func dismissCard() async {
        guard let card = snapshot?.wrapUpCard else { return }
        await dismissCard(for: card.sprintStart)
    }

    // MARK: - Private

    private func dismissCard(for sprintStart: CalendarDay) async {
        do {
            try await interactor.dismissWrapUpCard(for: sprintStart)
        } catch is PersistenceError {
            retry = { [weak self] in await self?.dismissCard(for: sprintStart) }
            alert = Self.saveErrorAlert
        } catch {
            // Guards: silent.
        }
    }

    /// Runs one row command. A `PersistenceError` shows O-5 with a retry; guard errors are silent,
    /// the stream already shows the truth (SP TSD 9.2).
    private func run(
        _ taskID: TaskID,
        announcing text: String?,
        _ command: @escaping @MainActor (any MySprintInteractor) async throws -> Void
    ) async {
        inFlight.insert(taskID)
        defer { inFlight.remove(taskID) }
        do {
            try await command(interactor)
            if let text { announcement = MySprintAnnouncement(text: text) }
        } catch is PersistenceError {
            retry = { [weak self] in await self?.run(taskID, announcing: text, command) }
            alert = Self.saveErrorAlert
        } catch {
            // TaskActionError: silent.
        }
    }
}
