import Foundation

/// The data-change rule and the bar helpers (BT TSD 5.1 `+DataChange`, 5.2). Track 1 implements them;
/// both tracks call them.
extension CoreInteractor {
    /// Call after every successful write of task, bucket or sprint data, before showing the action's
    /// own bar (BT TSD 5.2): ends the bars whose window says `endsOnDataChange`. Never after a failed write.
    func recordDataChange() async {
        await transientBarManager.endBarsThatEndOnDataChange()
    }

    /// Shows an undo toast with the window from `TransientBarTimingPolicy` and the AT state.
    func showUndo(_ payload: UndoPayload) async {
        await showTransientBar(.undo(payload))
    }

    /// Dismisses the given bars (BT TSD 5.5, `UndoInvalidationPolicy`).
    func endBars(_ ids: [TransientBarID]) async {
        guard !ids.isEmpty else { return }
        await transientBarManager.dismiss(ids)
    }

    /// A new bar with a new id; the window follows its kind and whether VoiceOver or Switch Control runs
    /// at this moment (BT TSD 6.10; SP AC-53).
    func showTransientBar(_ kind: TransientBar.Kind) async {
        let assistiveTechnologyRunning = await transientBarManager.isAssistiveTechnologyRunning()
        let window = TransientBarTimingPolicy.window(
            for: kind.tag,
            assistiveTechnologyRunning: assistiveTechnologyRunning
        )
        let bar = TransientBar(id: TransientBarID(rawValue: UUID()), kind: kind)
        await transientBarManager.show(bar, window: window)
    }
}
