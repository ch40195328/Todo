import Foundation
import Observation

/// The S-03 container: one navigation stack, "Close" on every step, closes by itself at sprint end.
/// SC TSD 9.2. Track A. No alert: closing never shows an error (AC-13).
@MainActor
@Observable
final class WrapUpFlowViewModel {
    enum CloseReason: Hashable {
        case user
        case system
    }

    /// Pushed steps; the root is `launch.rootStep`.
    var path: [WrapUpStep] = []
    /// The View then calls `dismissSheet()`.
    private(set) var shouldDismiss = false

    let launch: WrapUpLaunch
    @ObservationIgnored private var closeReason: CloseReason?
    @ObservationIgnored private var onFlowClosedHandlers: [WrapUpStep: @MainActor () -> Void] = [:]

    private let interactor: any WrapUpFlowInteractor

    init(interactor: any WrapUpFlowInteractor, launch: WrapUpLaunch) {
        self.interactor = interactor
        self.launch = launch
    }

    var rootStep: WrapUpStep { launch.rootStep }

    /// View `.task`: follows `wrapUpFlowUpdates(for:)`; `.ended` -> `finish(.system)`.
    func start() async {
        for await status in interactor.wrapUpFlowUpdates(for: launch.sprintStart) where status == .ended {
            await finish(.system)
            return
        }
    }

    /// Pushes a step (S-03a "Next: plan next sprint" and "Plan next sprint"). Ignored once closing.
    func push(_ step: WrapUpStep) {
        guard closeReason == nil else { return }
        path.append(step)
    }

    /// Records a hosted step's `onFlowClosed` when the View builds it (cached in `@State`).
    func register(_ step: WrapUpStep, onFlowClosed: @escaping @MainActor () -> Void) {
        onFlowClosedHandlers[step] = onFlowClosed
    }

    /// Removes a popped step's handler (the View never pops the root).
    func unregister(_ step: WrapUpStep) {
        onFlowClosedHandlers[step] = nil
    }

    /// Every "Close" and `WrapUpFlowActions.closeFlow`: `finish(.user)`.
    func closeTapped() async {
        await finish(.user)
    }

    /// `.onDisappear` (covers swipe down): `finish(.user)` unless a reason is set.
    func sheetDidDisappear() async {
        guard closeReason == nil else { return }
        await finish(.user)
    }

    /// Idempotent: each live step's `onFlowClosed` once; for `.user` awaits `closeWrapUpFlow(for:)`;
    /// then `shouldDismiss = true`. Never shows an alert (AC-13).
    func finish(_ reason: CloseReason) async {
        guard closeReason == nil else { return }
        closeReason = reason
        let handlers = onFlowClosedHandlers
        onFlowClosedHandlers = [:]
        handlers.values.forEach { $0() }
        if reason == .user {
            await interactor.closeWrapUpFlow(for: launch.sprintStart)
        }
        shouldDismiss = true
    }
}
