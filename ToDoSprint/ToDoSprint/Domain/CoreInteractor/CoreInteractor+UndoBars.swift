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
    /// The day is evaluated first (`ensureDayEvaluated()`), and again after the restore (`evaluateDay()`,
    /// BT TSD 5.4.1), so a restored task lands where it belongs today (carried, moved or expired).
    func undo(_ barID: TransientBarID) async throws {
        try await ensureDayEvaluated()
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
        await evaluateDay()
    }

    /// Not a data change.
    func dismissBar(_ barID: TransientBarID) async {
        await endBars([barID])
    }
}
