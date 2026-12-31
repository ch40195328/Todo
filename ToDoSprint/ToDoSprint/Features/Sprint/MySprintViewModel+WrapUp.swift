import Foundation

/// The card and the More menu entry of S-02 (SC TSD 9.1, SP TSD 8.3). Track A. `dismissCard()` is in
/// `MySprintViewModel.swift` (it needs the private alert state).
extension MySprintViewModel {
    /// The card or compact row: `.wrapUp(WrapUpLaunch(sprintStart: card.sprintStart, rootStep: card.startStep))`
    /// from the latest snapshot (the S-03 start rule). No card: nothing happens.
    func openWrapUp() {
        guard let card = snapshot?.wrapUpCard else { return }
        presented = .wrapUp(WrapUpLaunch(sprintStart: card.sprintStart, rootStep: card.startStep))
    }

    /// The More menu "Plan next sprint" / "Plan this sprint":
    /// `.wrapUp(WrapUpLaunch(sprintStart: snapshot.sprint.start, rootStep: .planning(snapshot.planningEntry)))`.
    /// Opens planning directly even when something is unfinished; the card stays the way to the check
    /// (SC AC-2, SP AC-60).
    func openPlanning() {
        guard let snapshot else { return }
        presented = .wrapUp(WrapUpLaunch(sprintStart: snapshot.sprint.start, rootStep: .planning(snapshot.planningEntry)))
    }

    /// The More menu label: "Plan next sprint" | "Plan this sprint" (from the loaded display).
    var planMenuTitle: String {
        guard case .loaded(let display) = state else { return MySprintDisplayMapper.planMenuTitle(for: .planNextSprint) }
        return display.planMenuTitle
    }

    var moreMenuTitle: String { "More" }
    var notNowTitle: String { WrapUpCardDisplayMapper.notNowTitle }
}
