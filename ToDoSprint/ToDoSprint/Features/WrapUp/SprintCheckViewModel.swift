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

    init(interactor: any SprintCheckInteractor, sprintStart: CalendarDay, locale: Locale = .autoupdatingCurrent) {
        self.interactor = interactor
        self.sprintStart = sprintStart
        self.locale = locale
    }

    /// View `.task`: follows `sprintCheckUpdates(for:)`.
    func start() async {
        fatalError("Iteration 4 stub")
    }

    /// Inserts into `inFlight`, calls `applyChoice`, removes when the row leaves or the call fails.
    /// `PersistenceError` -> `alert`; `SprintCheckError` and `TaskActionError.taskNotFound` are ignored.
    func choose(_ choice: SprintCheckChoice, for taskID: TaskID) async {
        fatalError("Iteration 4 stub")
    }

    /// "Try Again" on O-5: repeats the same `applyChoice`.
    func retryAfterAlert() async {
        fatalError("Iteration 4 stub")
    }

    /// "OK" on O-5: the row stays.
    func dismissAlert() {
        fatalError("Iteration 4 stub")
    }
}
