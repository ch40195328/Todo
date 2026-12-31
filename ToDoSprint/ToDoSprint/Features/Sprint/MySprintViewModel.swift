import Foundation
import Observation

/// S-02. TSD SP 8.3, iteration 2 subset (no wrap-up card, planning or settings).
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
            let display = MySprintDisplayMapper.display(for: snapshot, locale: locale)
            if state != .loaded(display) {
                state = .loaded(display)
            }
        }
    }

    // MARK: - Intents (TSD SP 8.3)

    /// This sprint row: `markDone`; Done row: `markNotDone` (AC-24, AC-31).
    func toggleDone(_ taskID: TaskID) async {
        fatalError("Iteration 2 stub")
    }

    /// Row tap: S-05 edit; changes nothing.
    func openTask(_ taskID: TaskID) {
        fatalError("Iteration 2 stub")
    }

    func sendBack(_ taskID: TaskID) async {
        fatalError("Iteration 2 stub")
    }

    func delete(_ taskID: TaskID) async {
        fatalError("Iteration 2 stub")
    }

    /// "+" and "New task": S-05 new, origin `.mySprint`.
    func newTask() {
        fatalError("Iteration 2 stub")
    }

    /// "Add existing tasks": S-04.
    func addExisting() {
        fatalError("Iteration 2 stub")
    }

    /// "Try Again" on O-5: repeats the failed call.
    func retryAfterAlert() async {
        fatalError("Iteration 2 stub")
    }

    /// "OK" on O-5.
    func dismissAlert() {
        fatalError("Iteration 2 stub")
    }
}
