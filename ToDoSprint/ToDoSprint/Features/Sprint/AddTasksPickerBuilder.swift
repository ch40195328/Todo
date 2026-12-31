import SwiftUI

/// Builds S-04 from its feature protocol (PATTERNS 7, TSD SP 7). From My Sprint `fixedSlot`, `onAdded`
/// and `closeFlow` are all nil; planning (later) passes the planned slot, its count callback and close.
@MainActor
struct AddTasksPickerBuilder {
    private let interactor: any AddTasksPickerInteractor

    init(interactor: any AddTasksPickerInteractor) {
        self.interactor = interactor
    }

    func build(
        fixedSlot: SprintSlot? = nil,
        onAdded: (@MainActor (Int) -> Void)? = nil,
        closeFlow: (@MainActor () -> Void)? = nil
    ) -> AddTasksPickerView {
        AddTasksPickerView(viewModel: AddTasksPickerViewModel(
            interactor: interactor,
            fixedSlot: fixedSlot,
            onAdded: onAdded,
            closeFlow: closeFlow
        ))
    }
}
