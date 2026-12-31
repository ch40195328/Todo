import Foundation

/// The app-level overlay: undo toasts (O-1) and the "Add to this sprint?" offer (O-2). TSD BT 7.
@MainActor
protocol TransientBarsInteractor {
    /// The live bars, oldest first; emits the current value, then on every change.
    func transientBarUpdates() -> AsyncStream<[TransientBar]>
    /// Restores by payload (BT TSD 5.4). Throws `UndoError`, `PersistenceError`.
    func undo(_ barID: TransientBarID) async throws
    /// Adds the offered task to this sprint (AC-39). Throws `UndoError`, `PersistenceError`.
    func acceptSprintOffer(_ barID: TransientBarID) async throws
    /// Swipe down on O-2; not a data change.
    func dismissBar(_ barID: TransientBarID) async
}
