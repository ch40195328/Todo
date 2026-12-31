import SwiftUI

/// S-04 Add tasks picker (sheet). SP UX 4.
/// Iteration 2 stub: an empty shell; Track 2 lays out the segment, the multi-select list, the empty
/// states and the bottom button, and starts `viewModel.load()`.
struct AddTasksPickerView: View {
    @State private var viewModel: AddTasksPickerViewModel

    init(viewModel: AddTasksPickerViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            List {}
                .listStyle(.insetGrouped)
        }
    }
}
