import Foundation
import Observation

/// S-03b Sprint planning, both modes, from every entry. PL TSD 8.1. Track B. There is no leave intent:
/// closing planning decides nothing (AC-8, AC-47).
@MainActor
@Observable
final class PlanningViewModel {
    enum State: Equatable {
        case loading
        case loaded(PlanningDisplay)
        /// The mode for the day changed: `closeFlow()` is called, with no message.
        case ended
    }

    private(set) var state: State = .loading
    /// Set from the first snapshot.
    private(set) var target: PlanningTarget? = nil
    /// A row's Add and Skip are disabled while either is saving.
    private(set) var inFlight: Set<TaskID> = []
    /// "Add other tasks" pushes the picker with the planned slot fixed.
    var isPickerPresented = false
    /// O-5 action variant "Nothing was changed. Try again."; "Try Again" repeats the call (AC-21).
    private(set) var alert: SaveErrorAlert? = nil
    /// Posted on the next snapshot after an Add, a Skip or a picker Add (PL TSD 8.3).
    private(set) var pendingAnnouncement: String? = nil

    let mode: PlanningEntry
    private let interactor: any SprintPlanningInteractor
    private let closeFlow: @MainActor () -> Void
    /// Formats the dates; tests pass en_GB.
    private let locale: Locale

    @ObservationIgnored private var snapshot: PlanningSnapshot?
    /// An announcement waiting for the snapshot that shows its change: for a row, the first snapshot
    /// without that row (it may arrive before or after the call returns); for the picker, the next one.
    @ObservationIgnored private var queued: (taskID: TaskID?, make: (PlanningSnapshot) -> String)?
    /// The call O-5 "Try Again" repeats.
    @ObservationIgnored private var retry: (@MainActor () async -> Void)?

    init(
        interactor: any SprintPlanningInteractor,
        mode: PlanningEntry,
        closeFlow: @escaping @MainActor () -> Void,
        locale: Locale = .autoupdatingCurrent
    ) {
        self.interactor = interactor
        self.mode = mode
        self.closeFlow = closeFlow
        self.locale = locale
    }

    /// View `.task`: follows `planningUpdates(for: mode)`.
    func start() async {
        for await update in interactor.planningUpdates(for: mode) {
            switch update {
            case .snapshot(let next):
                apply(next)
            case .ended:
                state = .ended
                closeFlow()
                return
            }
        }
    }

    /// Add -> `acceptSuggestion(_:for: target)`.
    func add(_ taskID: TaskID) async {
        await perform(taskID, retrying: { [weak self] in await self?.add(taskID) }) { interactor, target in
            try await interactor.acceptSuggestion(taskID, for: target)
        } announce: { title in
            { PlanningAnnouncements.added(title: title, snapshot: $0) }
        }
    }

    /// Skip -> `skipSuggestion(_:for: target)`.
    func skip(_ taskID: TaskID) async {
        await perform(taskID, retrying: { [weak self] in await self?.skip(taskID) }) { interactor, target in
            try await interactor.skipSuggestion(taskID, for: target)
        } announce: { title in
            { _ in PlanningAnnouncements.skipped(title: title) }
        }
    }

    /// "Add other tasks": `isPickerPresented = true`.
    func addOtherTasks() {
        isPickerPresented = true
    }

    /// The picker's `onAdded`: queues "2 tasks added to next sprint. Next sprint: 7 hours." for the next
    /// snapshot.
    func pickerDidAdd(count: Int) {
        queued = (nil, { PlanningAnnouncements.pickerAdded(count: count, snapshot: $0) })
    }

    /// "Done" in "All suggestions handled.": `closeFlow()`.
    func done() {
        closeFlow()
    }

    /// "Try Again" on O-5: repeats the failed call.
    func retryAfterAlert() async {
        let action = retry
        alert = nil
        retry = nil
        await action?()
    }

    /// "OK" on O-5: the row stays.
    func dismissAlert() {
        alert = nil
        retry = nil
    }

    /// The View posted `pendingAnnouncement`.
    func announcementPosted() {
        pendingAnnouncement = nil
    }

    // MARK: - Private

    private func apply(_ next: PlanningSnapshot) {
        snapshot = next
        if target == nil { target = next.window.target }
        refreshDisplay()
        if let queued, queued.taskID.map({ id in !next.suggestions.contains { $0.task.id == id } }) ?? true {
            pendingAnnouncement = queued.make(next)
            self.queued = nil
        }
    }

    private func refreshDisplay() {
        guard let snapshot, state != .ended else { return }
        let display = State.loaded(PlanningDisplayMapper.display(for: snapshot, inFlight: inFlight, locale: locale))
        if state != display { state = display }
    }

    /// `PersistenceError` (and any other failure to save) -> O-5 with a retry; the row stays and earlier
    /// choices stay saved (AC-21). `PlanningError` and `TaskActionError` are silent: the stream shows
    /// the truth (SP TSD 9.2). On success the announcement waits for the snapshot without the row.
    private func perform(
        _ taskID: TaskID,
        retrying action: @escaping @MainActor () async -> Void,
        _ body: (any SprintPlanningInteractor, PlanningTarget) async throws -> Void,
        announce: (String) -> (PlanningSnapshot) -> String
    ) async {
        guard let target, !inFlight.contains(taskID) else { return }
        let title = snapshot?.suggestions.first { $0.task.id == taskID }?.task.title ?? ""
        inFlight.insert(taskID)
        refreshDisplay()
        defer {
            inFlight.remove(taskID)
            refreshDisplay()
        }
        do {
            try await body(interactor, target)
            queued = (taskID, announce(title))
            if let snapshot { apply(snapshot) }
        } catch is PlanningError {
            // Silent: the row has left or will leave through the stream.
        } catch is TaskActionError {
            // Silent, as above.
        } catch {
            retry = action
            alert = SaveErrorAlert(title: "Couldn't save", message: "Nothing was changed. Try again.")
        }
    }
}
