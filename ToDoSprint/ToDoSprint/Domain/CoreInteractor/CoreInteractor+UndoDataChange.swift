import Foundation

/// The data-change rule and the bar helpers (BT TSD 5.1 `+DataChange`, 5.2). Track 1 implements them;
/// both tracks call them.
extension CoreInteractor {
    /// Call after every successful write of task, bucket or sprint data, before showing the action's
    /// own bar (BT TSD 5.2): ends the bars whose window says `endsOnDataChange`. Never after a failed write.
    func recordDataChange() async {
        fatalError("Iteration 2 stub")
    }

    /// Shows an undo toast with the window from `TransientBarTimingPolicy` and the AT state.
    func showUndo(_ payload: UndoPayload) async {
        fatalError("Iteration 2 stub")
    }

    /// Dismisses the given bars (BT TSD 5.5, `UndoInvalidationPolicy`).
    func endBars(_ ids: [TransientBarID]) async {
        fatalError("Iteration 2 stub")
    }
}
