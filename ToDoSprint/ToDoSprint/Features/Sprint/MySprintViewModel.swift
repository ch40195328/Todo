import Foundation
import Observation

/// "Day 5 of 14, last day Sat 12 Jan". The header is list content and scrolls away (DS-1).
struct HeaderDisplay: Hashable, Sendable {
    let positionText: String
    /// "Day 5 of 14, last day Saturday 12 January".
    let accessibilityLabel: String
}

/// "Nothing in this sprint yet" / "Add the tasks you're committing to for this sprint."
struct EmptyStateDisplay: Hashable, Sendable {
    let title: String
    let message: String
}

/// Iteration 0 subset of `MySprintDisplay`: the header and the full-empty state.
struct MySprintDisplay: Hashable, Sendable {
    let header: HeaderDisplay
    let emptyState: EmptyStateDisplay
}

/// S-02. TSD SP 8.3 (iteration 0 subset).
@MainActor
@Observable
final class MySprintViewModel {
    enum State: Equatable {
        case loading
        case loaded(MySprintDisplay)
    }

    private(set) var state: State = .loading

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
}
