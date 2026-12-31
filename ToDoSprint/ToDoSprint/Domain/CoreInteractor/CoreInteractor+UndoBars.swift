import Foundation

/// The app-level overlay (BT TSD 5.1 `+TransientBars`, named `+UndoBars` for the Track 1 ownership
/// glob `+Undo*`). Track 1.
extension CoreInteractor: TransientBarsInteractor {
    /// `transientBarManager.barUpdates()`.
    func transientBarUpdates() -> AsyncStream<[TransientBar]> {
        transientBarManager.barUpdates()
    }

    /// BT TSD 5.4: peek (gone or not `.undo`: `UndoError.noLongerAvailable`), `UndoGuardPolicy`, `restore`,
    /// then dismiss the bar and `recordDataChange()` (tapping Undo is a data change, APP-FLOW O-1).
    /// A `PersistenceError` leaves the bar, so "Try Again" can call this again.
    /// No day evaluation follows yet: it arrives with rollover and Expired (BT TSD 5.4.1).
    func undo(_ barID: TransientBarID) async throws {
        guard let bar = await transientBarManager.bar(barID), case .undo(let payload) = bar.kind else {
            throw UndoError.noLongerAvailable
        }
        let buckets = try await bucketManager.buckets()
        guard UndoGuardPolicy.canRestore(payload, buckets: buckets) else {
            await endBars([barID])
            throw UndoError.noLongerAvailable
        }
        do {
            try await restore(payload)
        } catch TaskActionError.taskNotFound {
            await endBars([barID])
            throw UndoError.noLongerAvailable
        }
        await endBars([barID])
        await recordDataChange()
    }

    /// Not a data change.
    func dismissBar(_ barID: TransientBarID) async {
        await endBars([barID])
    }
}
