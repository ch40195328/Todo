import SwiftUI

/// Builds S-03a as a hosted step of the S-03 container (PATTERNS 7, SC TSD 8.1). `onFlowClosed` is a
/// no-op: the check records nothing on close.
@MainActor
struct SprintCheckBuilder {
    private let interactor: any SprintCheckInteractor
    private let sprintStart: CalendarDay
    private let actions: WrapUpFlowActions

    init(interactor: any SprintCheckInteractor, sprintStart: CalendarDay, actions: WrapUpFlowActions) {
        self.interactor = interactor
        self.sprintStart = sprintStart
        self.actions = actions
    }

    func makeHostedStep() -> WrapUpHostedStep {
        WrapUpHostedStep(
            view: AnyView(SprintCheckView(
                viewModel: SprintCheckViewModel(interactor: interactor, sprintStart: sprintStart),
                actions: actions
            )),
            onFlowClosed: {}
        )
    }
}
