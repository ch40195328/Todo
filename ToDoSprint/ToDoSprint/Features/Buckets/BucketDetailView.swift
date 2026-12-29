import SwiftUI

/// S-08 Bucket detail, pushed from S-07. The task editor sheet comes in as a builder closure
/// (PATTERNS 7); it runs inside `body` and must not do real work.
struct BucketDetailView: View {
    @State private var viewModel: BucketDetailViewModel
    private let taskEditor: @MainActor (TaskEditorLaunch) -> AnyView

    init(viewModel: BucketDetailViewModel, taskEditor: @escaping @MainActor (TaskEditorLaunch) -> AnyView) {
        _viewModel = State(initialValue: viewModel)
        self.taskEditor = taskEditor
    }

    var body: Never {
        fatalError("Iteration 1 stub")
    }
}
