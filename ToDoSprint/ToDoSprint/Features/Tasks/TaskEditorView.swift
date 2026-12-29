import SwiftUI

/// S-05 Task editor sheet (new and edit).
struct TaskEditorView: View {
    @State private var viewModel: TaskEditorViewModel

    init(viewModel: TaskEditorViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: Never {
        fatalError("Iteration 1 stub")
    }
}
