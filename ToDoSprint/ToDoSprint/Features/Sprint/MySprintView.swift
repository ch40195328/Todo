import SwiftUI

/// S-02: large title "My Sprint", the header section and the empty state.
struct MySprintView: View {
    /// Owned as state so a rebuilt View keeps its loaded display.
    @State private var viewModel: MySprintViewModel

    init(viewModel: MySprintViewModel) {
        _viewModel = State(initialValue: viewModel)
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

/// The inset grouped list: the header as its first, non-interactive section, then the empty state.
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
            Section {
                ContentUnavailableView {
                    Label(display.emptyState.title, systemImage: emptyStateSymbol)
                } description: {
                    Text(display.emptyState.message)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
                .accessibilityIdentifier("mySprint.emptyState")
            }
        }
        .listStyle(.insetGrouped)
        .onAppear { isHeaderFocused = true }
    }
}
