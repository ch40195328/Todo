import SwiftUI

/// S-07 My Buckets. Destinations come in as builder closures (PATTERNS 7); they run inside `body`
/// and must not do real work.
struct BucketListView: View {
    @State private var viewModel: BucketListViewModel
    private let bucketDetail: @MainActor (BucketID) -> AnyView
    private let bucketName: @MainActor (BucketNameMode, @escaping @MainActor (BucketID) -> Void) -> AnyView
    private let taskEditor: @MainActor (TaskEditorLaunch) -> AnyView

    init(
        viewModel: BucketListViewModel,
        bucketDetail: @escaping @MainActor (BucketID) -> AnyView,
        bucketName: @escaping @MainActor (BucketNameMode, @escaping @MainActor (BucketID) -> Void) -> AnyView,
        taskEditor: @escaping @MainActor (TaskEditorLaunch) -> AnyView
    ) {
        _viewModel = State(initialValue: viewModel)
        self.bucketDetail = bucketDetail
        self.bucketName = bucketName
        self.taskEditor = taskEditor
    }

    var body: Never {
        fatalError("Iteration 1 stub")
    }
}
