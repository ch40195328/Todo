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
                        Button {
                            viewModel.openTask(row.id)
                        } label: {
                            TaskRowView(row: row)
                        }
                        .tint(.primary)
                        .accessibilityIdentifier("bucketDetail.row")
                    }
                }
            }
            .listStyle(.insetGrouped)
        }
    }
}
