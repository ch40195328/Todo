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
        fatalError("Iteration 4 stub")
    }

    /// Add -> `acceptSuggestion(_:for: target)`.
    func add(_ taskID: TaskID) async {
        fatalError("Iteration 4 stub")
    }

    /// Skip -> `skipSuggestion(_:for: target)`.
    func skip(_ taskID: TaskID) async {
        fatalError("Iteration 4 stub")
    }

    /// "Add other tasks": `isPickerPresented = true`.
    func addOtherTasks() {
        fatalError("Iteration 4 stub")
    }

    /// The picker's `onAdded`: queues "2 tasks added to next sprint. Next sprint: 7 hours." for the next
    /// snapshot.
    func pickerDidAdd(count: Int) {
        fatalError("Iteration 4 stub")
    }

    /// "Done" in "All suggestions handled.": `closeFlow()`.
    func done() {
        fatalError("Iteration 4 stub")
    }

    /// "Try Again" on O-5: repeats the failed call.
    func retryAfterAlert() async {
        fatalError("Iteration 4 stub")
    }

    /// "OK" on O-5: the row stays.
    func dismissAlert() {
        fatalError("Iteration 4 stub")
    }
}
