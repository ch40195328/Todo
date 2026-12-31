import Foundation
import Observation

/// S-03a Sprint check. SC TSD 9.3. Track A. Holds no navigation closures: the View binds
/// "Next: plan next sprint" / "Plan next sprint" and "Close" to `WrapUpFlowActions`.
@MainActor
@Observable
final class SprintCheckViewModel {
    enum State: Equatable {
        case loading
        case populated(SprintCheckDisplay)
        case nothingLeft(SprintCheckCompleteDisplay)
        /// Shows nothing new; the container closes via its own stream.
        case ended
    }

    private(set) var state: State = .loading
    /// A row's three buttons are disabled from the tap until the row leaves or the call fails (AC-12).
    private(set) var inFlight: Set<TaskID> = []
    /// O-5 action variant "Couldn't save" / "Nothing was changed. Try again." (AC-23).
    private(set) var alert: SaveErrorAlert? = nil
    /// Set when the snapshot after a successful choice no longer contains the row.
    private(set) var announcement: String? = nil

    let sprintStart: CalendarDay
    private let interactor: any SprintCheckInteractor
    /// Formats the dates; tests pass en_GB.
    private let locale: Locale
    /// The latest snapshot.
    @ObservationIgnored private var snapshot: SprintCheckSnapshot?
    /// Successful choices whose row has not left yet: what to announce when it does.
    @ObservationIgnored private var pendingChoices: [TaskID: (SprintCheckChoice, PlacedTask)] = [:]
    /// The call "Try Again" repeats.
    @ObservationIgnored private var retry: (choice: SprintCheckChoice, taskID: TaskID)?

    init(interactor: any SprintCheckInteractor, sprintStart: CalendarDay, locale: Locale = .autoupdatingCurrent) {
        self.interactor = interactor
        self.sprintStart = sprintStart
        self.locale = locale
    }

    /// View `.task`: follows `sprintCheckUpdates(for:)`.
    func start() async {
        for await update in interactor.sprintCheckUpdates(for: sprintStart) {
            switch update {
            case .snapshot(let next):
                apply(next)
            case .ended:
                state = .ended
            }
        }
    }

    /// Inserts into `inFlight`, calls `applyChoice`, removes when the row leaves or the call fails.
    /// `PersistenceError` -> `alert`; `SprintCheckError` and `TaskActionError.taskNotFound` are ignored.
    func choose(_ choice: SprintCheckChoice, for taskID: TaskID) async {
        guard !inFlight.contains(taskID) else { return }
        let placed = snapshot?.items.first { $0.task.id == taskID }
        inFlight.insert(taskID)
        refresh()
        do {
            try await interactor.applyChoice(choice, to: taskID, for: sprintStart)
            guard let placed else {
                inFlight.remove(taskID)
                return
            }
            if let snapshot, !snapshot.items.contains(where: { $0.task.id == taskID }) {
                // The stream already removed the row while the call ran.
                rowLeft(taskID, choice: choice, placed: placed, isLast: snapshot.items.isEmpty)
            } else {
                pendingChoices[taskID] = (choice, placed)
            }
        } catch is PersistenceError {
            inFlight.remove(taskID)
            retry = (choice, taskID)
            alert = SprintCheckDisplayMapper.saveErrorAlert
            refresh()
        } catch {
            // Guards: silent; the stream shows the truth.
            inFlight.remove(taskID)
            refresh()
        }
    }

    /// "Try Again" on O-5: repeats the same `applyChoice`.
    func retryAfterAlert() async {
        alert = nil
        guard let call = retry else { return }
        retry = nil
        await choose(call.choice, for: call.taskID)
    }

    /// "OK" on O-5: the row stays.
    func dismissAlert() {
        alert = nil
        retry = nil
    }

    // MARK: - Private

    private func apply(_ next: SprintCheckSnapshot) {
        snapshot = next
        let present = Set(next.items.map(\.task.id))
        for (taskID, pending) in pendingChoices where !present.contains(taskID) {
            rowLeft(taskID, choice: pending.0, placed: pending.1, isLast: next.items.isEmpty)
        }
        inFlight = inFlight.filter { present.contains($0) }
        refresh()
    }

    private func rowLeft(_ taskID: TaskID, choice: SprintCheckChoice, placed: PlacedTask, isLast: Bool) {
        pendingChoices[taskID] = nil
        inFlight.remove(taskID)
        announcement = SprintCheckDisplayMapper.announcement(for: choice, placed: placed, isLast: isLast)
        refresh()
    }

    /// Rebuilds the state from the latest snapshot and `inFlight`. `.ended` is final.
    private func refresh() {
        guard state != .ended, let snapshot else { return }
        let next: State = snapshot.items.isEmpty
            ? .nothingLeft(SprintCheckDisplayMapper.complete)
            : .populated(SprintCheckDisplayMapper.populated(
                snapshot.items, today: snapshot.today, busy: inFlight, locale: locale
            ))
        if state != next { state = next }
    }
}
