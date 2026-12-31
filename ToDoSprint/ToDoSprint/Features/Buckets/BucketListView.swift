import SwiftUI

/// S-07 My Buckets. Destinations come in as builder closures (PATTERNS 7); they run inside `body`
/// and must not do real work.
struct BucketListView: View {
    @State private var viewModel: BucketListViewModel
    private let bucketDetail: @MainActor (BucketID) -> AnyView
    private let bucketName: @MainActor (BucketNameMode, @escaping @MainActor (BucketID) -> Void) -> AnyView
    private let taskEditor: @MainActor (TaskEditorLaunch) -> AnyView
    private let expired: @MainActor () -> AnyView

    init(
        viewModel: BucketListViewModel,
        bucketDetail: @escaping @MainActor (BucketID) -> AnyView,
        bucketName: @escaping @MainActor (BucketNameMode, @escaping @MainActor (BucketID) -> Void) -> AnyView,
        taskEditor: @escaping @MainActor (TaskEditorLaunch) -> AnyView,
        expired: @escaping @MainActor () -> AnyView
    ) {
        _viewModel = State(initialValue: viewModel)
        self.bucketDetail = bucketDetail
        self.bucketName = bucketName
        self.taskEditor = taskEditor
        self.expired = expired
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("My Buckets")
                .navigationBarTitleDisplayMode(.large)
                .toolbar { toolbar }
                .navigationDestination(for: BucketID.self) { bucketID in
                    bucketDetail(bucketID)
                }
                .navigationDestination(for: ExpiredListDestination.self) { _ in
                    expired()
                }
        }
        .sheet(item: $viewModel.presented) { sheet in
            sheetContent(sheet)
        }
        .confirmationDialog(
            viewModel.deletionPrompt?.title ?? "",
            isPresented: deletionIsPresented,
            titleVisibility: .visible,
            presenting: viewModel.deletionPrompt
        ) { prompt in
            Button(prompt.confirmTitle, role: .destructive) {
                let bucketID = prompt.bucketID
                _Concurrency.Task { await viewModel.confirmDelete(bucketID) }
            }
            Button("Cancel", role: .cancel) { viewModel.cancelDelete() }
        } message: { prompt in
            Text(prompt.message)
        }
        .alert(
            viewModel.alert?.title ?? "",
            isPresented: alertIsPresented,
            presenting: viewModel.alert
        ) { _ in
            Button("Try Again") { _Concurrency.Task { await viewModel.retryAfterAlert() } }
            Button("OK", role: .cancel) { viewModel.dismissAlert() }
        } message: { alert in
            Text(alert.message)
        }
        .task { await viewModel.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            List {}
                .listStyle(.insetGrouped)
        case .noBuckets(let empty):
            ContentUnavailableView {
                Label(empty.title, systemImage: "folder")
            } description: {
                Text(empty.message)
            } actions: {
                Button("New bucket") { viewModel.newBucket() }
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("bucketList.empty.newBucket")
            }
        case .loaded(let display):
            BucketListContentView(display: display, viewModel: viewModel)
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button { viewModel.newBucket() } label: {
                Label("New bucket", systemImage: "folder.badge.plus")
            }
            .accessibilityIdentifier("bucketList.newBucket")
            Button { viewModel.newTask() } label: {
                Label("New task", systemImage: "plus")
            }
            .accessibilityIdentifier("bucketList.newTask")
        }
    }

    @ViewBuilder
    private func sheetContent(_ sheet: BucketListSheet) -> some View {
        switch sheet {
        case .bucketName(let mode):
            bucketName(mode) { bucketID in
                if case .create = mode { viewModel.bucketCreated(bucketID) }
            }
        case .taskEditor(let launch):
            taskEditor(launch)
        }
    }

    /// Dismissal clears the prompt. "Delete Bucket" carries the presented bucket id, so the order in
    /// which SwiftUI runs this setter and the button action does not matter.
    private var deletionIsPresented: Binding<Bool> {
        Binding(
            get: { viewModel.deletionPrompt != nil },
            set: { isPresented in
                if !isPresented { viewModel.cancelDelete() }
            }
        )
    }

    /// The alert closes only through its two buttons, which call the ViewModel themselves.
    private var alertIsPresented: Binding<Bool> {
        Binding(get: { viewModel.alert != nil }, set: { _ in })
    }
}
