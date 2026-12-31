import Foundation

/// The app-level overlay (BT TSD 5.1 `+TransientBars`, named `+UndoBars` for the Track 1 ownership
/// glob `+Undo*`). Track 1.
extension CoreInteractor: TransientBarsInteractor {
    /// `transientBarManager.barUpdates()`.
    func transientBarUpdates() -> AsyncStream<[TransientBar]> {
        fatalError("Iteration 2 stub")
    }

    /// BT TSD 5.4: peek (gone or not `.undo`: `UndoError.noLongerAvailable`), `UndoGuardPolicy`, `restore`,
    /// then dismiss the bar and `recordDataChange()`. A `PersistenceError` leaves the bar.
    func undo(_ barID: TransientBarID) async throws {
        fatalError("Iteration 2 stub")
    }

    /// Not a data change.
    func dismissBar(_ barID: TransientBarID) async {
        fatalError("Iteration 2 stub")
    }
}
