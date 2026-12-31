import Foundation

/// The card and the More menu entry of S-02 (SC TSD 9.1, SP TSD 8.3). Track A. These may move into
/// `MySprintViewModel.swift` when implemented (they need its private state).
extension MySprintViewModel {
    /// The card or compact row: `.wrapUp(WrapUpLaunch(sprintStart: card.sprintStart, rootStep: card.startStep))`
    /// from the latest snapshot.
    func openWrapUp() {
        fatalError("Iteration 4 stub")
    }

    /// The More menu "Plan next sprint" / "Plan this sprint":
    /// `.wrapUp(WrapUpLaunch(sprintStart: snapshot.sprint.start, rootStep: .planning(snapshot.planningEntry)))`.
    func openPlanning() {
        fatalError("Iteration 4 stub")
    }

    /// "Not now": `dismissWrapUpCard(for:)`; on `PersistenceError` O-5 with retry, the card stays full.
    func dismissCard() async {
        fatalError("Iteration 4 stub")
    }
}
