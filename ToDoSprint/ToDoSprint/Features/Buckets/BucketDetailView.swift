import SwiftUI

/// S-08 Bucket detail, pushed from S-07. The task editor sheet comes in as a builder closure
/// (PATTERNS 7); it runs inside `body` and must not do real work.
struct BucketDetailView: View {
    @State private var viewModel: BucketDetailViewModel
    private let taskEditor: @MainActor (TaskEditorLaunch) -> AnyView

    @Environment(\.dismiss) private var dismiss

    init(viewModel: BucketDetailViewModel, taskEditor: @escaping @MainActor (TaskEditorLaunch) -> AnyView) {
        _viewModel = State(initialValue: viewModel)
        self.taskEditor = taskEditor
    }

    var body: some View {
        content
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: viewModel.newTask) {
                        Label(viewModel.newTaskTitle, systemImage: "plus")
                    }
                    .accessibilityIdentifier("bucketDetail.newTask")
                }
            }
            .sheet(item: $viewModel.presented) { launch in
                taskEditor(launch)
            }
            .onChange(of: viewModel.state) { _, state in
                if state == .bucketGone { dismiss() }
            }
            .addToSprintDialog(taskID: $viewModel.pullInChoice) { taskID, slot in
                _Concurrency.Task { await viewModel.addToSprint(taskID, slot: slot) }
            }
            .modifier(BucketDetailAlert(viewModel: viewModel))
            .onChange(of: viewModel.announcement) { _, announcement in
                if let announcement { AccessibilityNotification.Announcement(announcement.text).post() }
            }
            .task { await viewModel.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading, .bucketGone:
            List {}
                .listStyle(.insetGrouped)
        case .empty(let empty):
            ContentUnavailableView {
                Label(empty.title, systemImage: viewModel.emptyStateSymbol)
            } description: {
                Text(empty.message)
            } actions: {
                Button(viewModel.newTaskTitle, action: viewModel.newTask)
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("bucketDetail.emptyState.newTask")
            }
            .accessibilityIdentifier("bucketDetail.emptyState")
        case .tasks(let rows):
            List {
                Section {
                    ForEach(rows) { row in
                        BucketDetailTaskRow(row: row, viewModel: viewModel)
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }
}

/// O-5 action variant for the row actions: "Couldn't save" / "Nothing was changed. Try again." with
/// "Try Again" and "OK"; the row stays as it was (BT UX 4 "Save error").
private struct BucketDetailAlert: ViewModifier {
    let viewModel: BucketDetailViewModel

    func body(content: Content) -> some View {
        content.alert(
            viewModel.alert?.title ?? "",
            isPresented: Binding(
                get: { viewModel.alert != nil },
                set: { isPresented in if !isPresented { viewModel.dismissAlert() } }
            ),
            presenting: viewModel.alert
        ) { _ in
            Button(BucketDetailCopy.alertRetryTitle) {
                _Concurrency.Task { await viewModel.retryAfterAlert() }
            }
            Button(BucketDetailCopy.alertDismissTitle, role: .cancel) { viewModel.dismissAlert() }
        } message: { alert in
            Text(alert.message)
        }
    }
}
