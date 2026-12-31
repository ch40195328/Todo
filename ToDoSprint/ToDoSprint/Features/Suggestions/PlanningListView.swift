import SwiftUI

/// The S-03b list (PL UX 4.2, 4.6): the summary section (range and total, scrolls away, one element
/// with the header trait), then the suggestions under "Due in the next sprint" / "Due in this sprint",
/// or one message row ("Nothing due", "All suggestions handled." with "Done").
struct PlanningListView: View {
    let display: PlanningDisplay
    let viewModel: PlanningViewModel

    var body: some View {
        List {
            if let summary = display.summary {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(summary.rangeText)
                            .font(.headline)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(summary.totalText)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(summary.accessibilityLabel)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("planning.summary")
                }
            }
            contentSection
        }
        .listStyle(.insetGrouped)
    }

    @ViewBuilder
    private var contentSection: some View {
        switch display.content {
        case .suggestions(let rows):
            Section {
                ForEach(rows) { row in
                    SuggestionRowView(row: row, viewModel: viewModel)
                }
            } header: {
                Text(display.sectionHeader)
                    .accessibilityAddTraits(.isHeader)
            }
        case .nothingDue(let message):
            Section {
                ContentUnavailableView {
                    Label(message, systemImage: viewModel.nothingDueSymbol)
                }
                .accessibilityIdentifier("planning.nothingDue")
            }
        case .allHandled(let message, let doneTitle):
            Section {
                ContentUnavailableView {
                    Label(message, systemImage: viewModel.allHandledSymbol)
                } actions: {
                    Button(doneTitle) { viewModel.done() }
                        .accessibilityIdentifier("planning.done")
                }
                .accessibilityIdentifier("planning.allHandled")
            }
        case .noTasks:
            EmptyView()
        }
    }
}
