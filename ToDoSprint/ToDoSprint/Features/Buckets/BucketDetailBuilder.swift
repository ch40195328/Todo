import SwiftUI

/// Builds S-08 from its feature protocol; the task editor comes in as a closure built by the
/// composition root (PATTERNS 7). The closure runs inside `body` and must not do real work.
@MainActor
struct BucketDetailBuilder {
    private let interactor: any BucketDetailInteractor
    private let taskEditor: @MainActor (TaskEditorLaunch) -> AnyView

    init(
        interactor: any BucketDetailInteractor,
        taskEditor: @escaping @MainActor (TaskEditorLaunch) -> AnyView
    ) {
        self.interactor = interactor
        self.taskEditor = taskEditor
    }

    func build(bucketID: BucketID) -> BucketDetailView {
        BucketDetailView(
            viewModel: BucketDetailViewModel(interactor: interactor, bucketID: bucketID),
            taskEditor: taskEditor
        )
    }
}
