import Foundation
import Observation

/// One row of the S-01 length list: "2 weeks · last day Sat 12 Jan".
struct LengthRowDisplay: Hashable, Sendable, Identifiable {
    let length: SprintLength
    let title: String
    /// "2 weeks, last day Saturday 12 January".
    let accessibilityLabel: String
    let isSelected: Bool

    var id: Int { length.weeks }
}

/// "Couldn't start your sprint" / "Your choice is still selected. Try again."
struct SaveErrorAlert: Hashable, Sendable {
    let title: String
    let message: String
}

/// S-01. TSD SP 8.2. No skip or close intent.
@MainActor
@Observable
final class OnboardingViewModel {
    private(set) var rows: [LengthRowDisplay] = []
    /// Starts at `SprintLength.default`; never read from storage (SP AC-1, AC-4).
    private(set) var selected: SprintLength = .default
    private(set) var isStarting = false
    var alert: SaveErrorAlert?

    private let interactor: any OnboardingInteractor

    init(interactor: any OnboardingInteractor) {
        self.interactor = interactor
    }

    /// Follows `onboardingUpdates()` and rebuilds `rows` when the day changes.
    func load() async {
        fatalError("Iteration 0 stub")
    }

    func select(_ length: SprintLength) {
        fatalError("Iteration 0 stub")
    }

    /// "Start my first sprint": starts sprint 1 today with `selected`. On failure shows `alert`, keeps the selection.
    func start() async {
        fatalError("Iteration 0 stub")
    }
}
