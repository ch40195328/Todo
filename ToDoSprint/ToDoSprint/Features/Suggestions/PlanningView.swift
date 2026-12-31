import SwiftUI

/// S-03b shell: range and total as list content, Add and Skip as equal text buttons, bottom toolbar
/// "Add other tasks" pushing the picker from `pickerBuilder` with the planned slot fixed. Track B builds
/// the body.
struct PlanningView: View {
    @State private var viewModel: PlanningViewModel
    /// Slot and `onAdded` (`PlanningViewModel.pickerDidAdd(count:)`).
    private let pickerBuilder: @MainActor (SprintSlot, @escaping @MainActor (Int) -> Void) -> AnyView
    private let closeFlow: @MainActor () -> Void

    init(
        viewModel: PlanningViewModel,
        pickerBuilder: @escaping @MainActor (SprintSlot, @escaping @MainActor (Int) -> Void) -> AnyView,
        closeFlow: @escaping @MainActor () -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.pickerBuilder = pickerBuilder
        self.closeFlow = closeFlow
    }

    var body: some View {
        // Iteration 4 stub.
        EmptyView()
    }
}
