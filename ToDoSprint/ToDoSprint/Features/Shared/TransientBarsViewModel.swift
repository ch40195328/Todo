import Foundation
import Observation

/// The app-level overlay above the tab bar: undo toasts (O-1) and the offer (O-2). TSD BT 8.5,
/// iteration 2 subset (no O-6). Holds no timers: bars disappear when the stream drops them.
@MainActor
@Observable
final class TransientBarsViewModel {
    /// Newest last; at most three visible (D-12 A).
    private(set) var toasts: [UndoToastDisplay] = []
    /// Older live toasts collapsed into "2 more"; 0 hides the row.
    private(set) var collapsedCount: Int = 0
    /// "2 more" expands on tap.
    private(set) var isStackExpanded = false
    private(set) var offer: SprintOfferDisplay? = nil
    /// A tapped Undo or Add is disabled until its call returns.
    private(set) var inFlight: Set<TransientBarID> = []
    /// O-5 action variant; "Try Again" repeats the call.
    private(set) var alert: SaveErrorAlert? = nil

    private let interactor: any TransientBarsInteractor
    /// Formats the offered day; tests pass en_GB.
    private let locale: Locale

    init(interactor: any TransientBarsInteractor, locale: Locale = .autoupdatingCurrent) {
        self.interactor = interactor
        self.locale = locale
    }

    /// Follows `transientBarUpdates()`.
    func load() async {
        fatalError("Iteration 2 stub")
    }

    /// `UndoError.noLongerAvailable` is ignored silently.
    func undo(_ barID: TransientBarID) async {
        fatalError("Iteration 2 stub")
    }

    func accept(_ barID: TransientBarID) async {
        fatalError("Iteration 2 stub")
    }

    /// Swipe down on O-2.
    func dismiss(_ barID: TransientBarID) async {
        fatalError("Iteration 2 stub")
    }

    /// Tap on "2 more".
    func expandStack() {
        fatalError("Iteration 2 stub")
    }

    func retryAfterAlert() async {
        fatalError("Iteration 2 stub")
    }

    func dismissAlert() {
        fatalError("Iteration 2 stub")
    }
}
