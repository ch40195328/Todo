import SwiftUI

/// Builds S-07 from its feature protocol; the other screens come in as closures built by the
/// composition root (PATTERNS 7). `expired` is S-10, pushed from the Expired row (BT TSD 7 `expiredListBuilder`). The closures run inside `body` and must not do real work.
@MainActor
struct BucketListBuilder {
    private let interactor: any BucketListInteractor
    private let bucketDetail: @MainActor (BucketID) -> AnyView
    private let bucketName: @MainActor (BucketNameMode, @escaping @MainActor (BucketID) -> Void) -> AnyView
    private let taskEditor: @MainActor (TaskEditorLaunch) -> AnyView
    private let expired: @MainActor () -> AnyView

    init(
        interactor: any BucketListInteractor,
        bucketDetail: @escaping @MainActor (BucketID) -> AnyView,
        bucketName: @escaping @MainActor (BucketNameMode, @escaping @MainActor (BucketID) -> Void) -> AnyView,
        taskEditor: @escaping @MainActor (TaskEditorLaunch) -> AnyView,
        expired: @escaping @MainActor () -> AnyView
    ) {
        self.interactor = interactor
        self.bucketDetail = bucketDetail
        self.bucketName = bucketName
        self.taskEditor = taskEditor
        self.expired = expired
    }

    func build() -> BucketListView {
        BucketListView(
            viewModel: BucketListViewModel(interactor: interactor),
            bucketDetail: bucketDetail,
            bucketName: bucketName,
            taskEditor: taskEditor,
            expired: expired
        )
    }
}
