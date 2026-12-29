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
    private(set) var alert: SaveErrorAlert?

    /// The latest options from the interactor; rows are rebuilt from them and `selected`.
    @ObservationIgnored private var options: [SprintLengthOption] = []

    private let interactor: any OnboardingInteractor

    /// `locale` formats the dates; tests pass en_GB.
    private let locale: Locale

    init(interactor: any OnboardingInteractor, locale: Locale = .autoupdatingCurrent) {
        self.interactor = interactor
        self.locale = locale
    }

    /// Follows `onboardingUpdates()` and rebuilds `rows` when the day changes.
    func load() async {
        for await snapshot in interactor.onboardingUpdates() {
            options = snapshot.options
            rebuildRows()
        }
    }

    func select(_ length: SprintLength) {
        guard length != selected else { return }
        selected = length
        rebuildRows()
    }

    /// "Start my first sprint": starts sprint 1 today with `selected`. On failure shows `alert`, keeps the selection.
    /// The route switches to My Sprint when the stored schedule is emitted, so success needs no state here.
    func start() async {
        guard !isStarting else { return }
        isStarting = true
        defer { isStarting = false }
        do {
            _ = try await interactor.startFirstSprint(length: selected)
        } catch {
            alert = SaveErrorAlert(
                title: "Couldn't start your sprint",
                message: "Your choice is still selected. Try again."
            )
        }
    }

    func dismissAlert() {
        alert = nil
    }

    private func rebuildRows() {
        rows = LengthRowDisplayMapper.rows(options: options, selected: selected, locale: locale)
    }
}
