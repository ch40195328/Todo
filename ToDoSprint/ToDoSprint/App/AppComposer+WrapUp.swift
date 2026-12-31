import SwiftUI

/// The S-03 container's steps (SC TSD 8.1 "App builds `stepBuilder`", PL TSD 7).
extension AppComposer {
    /// `.sprintCheck` -> S-03a; `.planning(mode)` -> S-03b with the picker's planning variant (planned
    /// slot fixed, `onAdded`, and the container's close).
    static func makeWrapUpStep(
        _ step: WrapUpStep,
        launch: WrapUpLaunch,
        actions: WrapUpFlowActions,
        core: CoreInteractor,
        picker: AddTasksPickerBuilder
    ) -> WrapUpHostedStep {
        switch step {
        case .sprintCheck:
            return SprintCheckBuilder(interactor: core, sprintStart: launch.sprintStart, actions: actions)
                .makeHostedStep()
        case .planning(let mode):
            return SprintPlanningBuilder(
                interactor: core,
                mode: mode,
                pickerBuilder: { slot, onAdded in
                    AnyView(picker.build(fixedSlot: slot, onAdded: onAdded, closeFlow: actions.closeFlow))
                },
                closeFlow: actions.closeFlow
            ).makeHostedStep()
        }
    }
}
