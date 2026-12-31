import Foundation
import Observation

/// The S-03 container: one navigation stack, "Close" on every step, closes by itself at sprint end.
/// SC TSD 9.2. Track A.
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
        fatalError("Iteration 4 stub")
    }

    /// Pushes a step (S-03a "Next: plan next sprint").
    func push(_ step: WrapUpStep) {
        fatalError("Iteration 4 stub")
    }

    /// Records a hosted step's `onFlowClosed` when the View builds it (cached in `@State`).
    func register(_ step: WrapUpStep, onFlowClosed: @escaping @MainActor () -> Void) {
        fatalError("Iteration 4 stub")
    }

    /// Removes a popped step's handler.
    func unregister(_ step: WrapUpStep) {
        fatalError("Iteration 4 stub")
    }

    /// Every "Close" and `WrapUpFlowActions.closeFlow`: `finish(.user)`.
    func closeTapped() async {
        fatalError("Iteration 4 stub")
    }

    /// `.onDisappear` (covers swipe down): `finish(.user)` unless a reason is set.
    func sheetDidDisappear() async {
        fatalError("Iteration 4 stub")
    }

    /// Idempotent: each live step's `onFlowClosed` once; for `.user` awaits `closeWrapUpFlow(for:)`;
    /// then `shouldDismiss = true`. Never shows an alert (AC-13).
    func finish(_ reason: CloseReason) async {
        fatalError("Iteration 4 stub")
    }
}
