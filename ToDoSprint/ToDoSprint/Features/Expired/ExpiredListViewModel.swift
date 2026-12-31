import Foundation
import Observation

/// The sheets S-10 presents; each is built by a builder closure (PATTERNS 7). EX TSD 8.2.
enum ExpiredSheet: Hashable, Identifiable, Sendable {
    /// S-11 as a sheet.
    case extend(TaskID)
    /// S-12: the task editor in mode `.expired`.
    case details(TaskID)

    var id: Self { self }
}

/// S-10 Expired. TSD EX 8.2. No sprint, move or deadline intent; no selection mode (EX AC-14, AC-30,
/// AC-40). Track B.
@MainActor
@Observable
final class ExpiredListViewModel {
    enum State: Equatable {
        case loading
        case rows([ExpiredTaskRowDisplay])
        /// The list became empty: the View pops to S-07, even when S-10 is not in front; the pop calls
        /// nothing (EX AC-34, AC-47).
        case emptied
    }

    /// "Expired".
    let title = "Expired"
    /// "Tasks whose deadline has passed."
    let caption = "Tasks whose deadline has passed."

    private(set) var state: State = .loading
    /// The sheet shown over S-10; set to nil when it closes.
    var presented: ExpiredSheet? = nil
    /// A row's buttons are disabled until its call returns.
    private(set) var inFlight: Set<TaskID> = []
    /// O-5 "Couldn't save" / "Nothing was changed. Try again."; "Try Again" repeats the call (EX AC-20).
    private(set) var alert: SaveErrorAlert? = nil
    /// "Submit expenses, marked done"; the View posts it.
    private(set) var announcement: String? = nil

    private let interactor: any ExpiredListInteractor
    /// Formats the dates; tests pass en_GB.
    let locale: Locale

    init(interactor: any ExpiredListInteractor, locale: Locale = .autoupdatingCurrent) {
        self.interactor = interactor
        self.locale = locale
    }

    /// Follows `expiredListUpdates()`; an empty snapshot sets `.emptied`.
    func load() async {
        fatalError("Iteration 3 stub")
    }

    /// `PersistenceError` -> `alert`; `TaskActionError.taskNotFound` -> silent.
    func markDone(_ taskID: TaskID) async {
        fatalError("Iteration 3 stub")
    }

    /// No prompt (EX AC-11). Errors as `markDone(_:)`.
    func delete(_ taskID: TaskID) async {
        fatalError("Iteration 3 stub")
    }

    /// Presents S-11 as a sheet.
    func extend(_ taskID: TaskID) {
        fatalError("Iteration 3 stub")
    }

    /// Presents S-12.
    func openDetails(_ taskID: TaskID) {
        fatalError("Iteration 3 stub")
    }

    /// O-5 "Try Again": repeats the failed call.
    func retryAfterAlert() async {
        fatalError("Iteration 3 stub")
    }

    /// O-5 "OK".
    func dismissAlert() {
        fatalError("Iteration 3 stub")
    }

    /// The View posted `announcement`.
    func announcementPosted() {
        fatalError("Iteration 3 stub")
    }
}
