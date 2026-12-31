import SwiftUI

/// S-02: large title "My Sprint", the header section and the content. The sheets come in as builder
/// closures (PATTERNS 7); they run inside `body` and must not do real work.
/// Iteration 2 stub: still the iteration 0 layout (header and full-empty state); Track 2 adds the
/// sections, rows, toolbar and sheets.
struct MySprintView: View {
    /// Owned as state so a rebuilt View keeps its loaded display.
    @State private var viewModel: MySprintViewModel
    private let taskEditor: @MainActor (TaskEditorLaunch) -> AnyView
    private let addTasks: @MainActor () -> AnyView

    init(
        viewModel: MySprintViewModel,
        taskEditor: @escaping @MainActor (TaskEditorLaunch) -> AnyView,
        addTasks: @escaping @MainActor () -> AnyView
    ) {
        _viewModel = State(initialValue: viewModel)
        self.taskEditor = taskEditor
        self.addTasks = addTasks
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(viewModel.title)
                .navigationBarTitleDisplayMode(.large)
        }
        .task { await viewModel.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            List {}
                .listStyle(.insetGrouped)
        case .loaded(let display):
            MySprintListView(display: display, emptyStateSymbol: viewModel.emptyStateSymbol)
        }
    }
}

/// The inset grouped list: the header as its first, non-interactive section, then the content.
private struct MySprintListView: View {
    let display: MySprintDisplay
    let emptyStateSymbol: String

    @AccessibilityFocusState private var isHeaderFocused: Bool

    var body: some View {
        List {
            Section {
                Text(display.header.positionText)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(display.header.accessibilityLabel)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("mySprint.header")
                    .accessibilityFocused($isHeaderFocused)
            }
            if case .fullEmpty(let emptyState, _) = display.content {
                Section {
                    ContentUnavailableView {
                        Label(emptyState.title, systemImage: emptyStateSymbol)
                    } description: {
                        Text(emptyState.message)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .accessibilityIdentifier("mySprint.emptyState")
                }
            }
        }
        .listStyle(.insetGrouped)
        .onAppear { isHeaderFocused = true }
    }
}
