import Foundation
import Observation

/// S-11 Extend. TSD EX 8.4. The selection is kept across snapshots and errors. Holds only its feature
/// protocol; `host.beforeApply` is an opaque closure. Track B.
@MainActor
@Observable
final class ExtendViewModel {
    enum State: Equatable {
        case loading
        case ready(ExtendDisplay)
        /// A nil snapshot (extended, gone or no longer in Expired): the View calls `host.finish()`.
        case finished
    }

    private(set) var state: State = .loading
    /// Starts at the snapshot's `currentKind` (EX AC-27).
    private(set) var kind: ExtendKindSelection = .firm
    private(set) var isCalendarExpanded = false
    /// Starts nil: no day preselected (D-15 A, EX AC-25).
    private(set) var chosenDay: CalendarDay? = nil
    /// The request "Try Again" repeats.
    private(set) var pendingRequest: ExtendRequest? = nil
    /// "Pick today or a later date." (EX AC-10), announced.
    private(set) var inlineMessage: String? = nil
    /// O-5: "Your date is still selected. Try again." for `.chosen`, else "Nothing was changed. Try again."
    private(set) var alert: SaveErrorAlert? = nil
    /// Pushed: `beforeApply` threw; the View pops back to S-12, which shows its own message.
    private(set) var returnToEditor = false

    let taskID: TaskID
    let host: ExtendHost
    private let interactor: any ExtendInteractor
    /// Formats the dates; tests pass en_GB.
    let locale: Locale

    init(interactor: any ExtendInteractor, taskID: TaskID, host: ExtendHost, locale: Locale = .autoupdatingCurrent) {
        self.interactor = interactor
        self.taskID = taskID
        self.host = host
        self.locale = locale
    }

    /// Follows `extendUpdates(for:)`; every snapshot recomputes the quick dates and the lower bound.
    func load() async {
        fatalError("Iteration 3 stub")
    }

    /// Saves nothing.
    func selectKind(_ kind: ExtendKindSelection) {
        fatalError("Iteration 3 stub")
    }

    func extendByOneDay() async {
        fatalError("Iteration 3 stub")
    }

    func extendByOneWeek() async {
        fatalError("Iteration 3 stub")
    }

    func toggleCalendar() {
        fatalError("Iteration 3 stub")
    }

    func chooseDay(_ day: CalendarDay) {
        fatalError("Iteration 3 stub")
    }

    /// A day before `earliestDay` sets `inlineMessage` and calls nothing.
    func saveChosenDay() async {
        fatalError("Iteration 3 stub")
    }

    func saveAsSomeday() async {
        fatalError("Iteration 3 stub")
    }

    /// O-5 "Try Again": `apply(pendingRequest)`.
    func retry() async {
        fatalError("Iteration 3 stub")
    }

    /// O-5 "OK": the selection stays.
    func dismissAlert() {
        fatalError("Iteration 3 stub")
    }

    /// Sheet "Cancel": no question.
    func cancel() {
        fatalError("Iteration 3 stub")
    }

    /// The View popped back to S-12 after `returnToEditor`.
    func returnedToEditor() {
        fatalError("Iteration 3 stub")
    }
}
