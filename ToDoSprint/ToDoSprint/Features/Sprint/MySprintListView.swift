import SwiftUI

/// The S-02 inset grouped list: the header as its first, non-interactive section (DS-1), then the
/// full-empty view or the This sprint, Next sprint and Done sections (SP UX 3.1, 3.6).
struct MySprintListView: View {
    let display: MySprintDisplay
    let viewModel: MySprintViewModel

    @AccessibilityFocusState private var isHeaderFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        List {
            headerSection
            if let card = display.card {
                WrapUpCardRow(card: card, viewModel: viewModel)
            }
            switch display.content {
            case .fullEmpty(let emptyState, let showsAddExisting):
                fullEmptySection(emptyState, showsAddExisting: showsAddExisting)
            case .sections(let thisSprint, let nextSprint, let done):
                thisSprintSection(thisSprint)
                if let nextSprint {
                    nextSprintSection(nextSprint)
                }
                if !done.isEmpty {
                    rowsSection(viewModel.doneSectionTitle, rows: done)
                }
            }
        }
        .listStyle(.insetGrouped)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .default, value: display)
        .onAppear { isHeaderFocused = true }
    }

    private var headerSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 4) {
                Text(display.header.positionText)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                if let effortText = display.header.effortText {
                    Text(effortText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(display.header.accessibilityLabel)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("mySprint.header")
            .accessibilityFocused($isHeaderFocused)
        }
    }

    private func fullEmptySection(_ emptyState: EmptyStateDisplay, showsAddExisting: Bool) -> some View {
        Section {
            ContentUnavailableView {
                Label(emptyState.title, systemImage: viewModel.emptyStateSymbol)
            } description: {
                Text(emptyState.message)
            } actions: {
                MySprintEmptyActions(viewModel: viewModel, showsAddExisting: showsAddExisting)
            }
            .frame(maxWidth: .infinity)
            .listRowBackground(Color.clear)
            .accessibilityIdentifier("mySprint.emptyState")
        }
    }

    @ViewBuilder
    private func thisSprintSection(_ thisSprint: ThisSprintDisplay) -> some View {
        switch thisSprint {
        case .rows(let rows):
            rowsSection(viewModel.thisSprintSectionTitle, rows: rows)
        case .inlineEmpty(let text, let showsAddExisting), .allDone(let text, let showsAddExisting):
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(text)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("mySprint.inlineEmpty")
                    MySprintEmptyActions(viewModel: viewModel, showsAddExisting: showsAddExisting)
                }
            } header: {
                sectionHeader(viewModel.thisSprintSectionTitle)
            }
        }
    }

    private func nextSprintSection(_ section: NextSprintSectionDisplay) -> some View {
        Section {
            ForEach(section.rows) { row in
                MySprintRowView(row: row, viewModel: viewModel)
            }
        } header: {
            sectionHeader(section.headerText)
                .accessibilityLabel(section.headerAccessibilityLabel)
        } footer: {
            Text(section.footerText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func rowsSection(_ title: String, rows: [MySprintRowDisplay]) -> some View {
        Section {
            ForEach(rows) { row in
                MySprintRowView(row: row, viewModel: viewModel)
            }
        } header: {
            sectionHeader(title)
        }
    }

    /// Wraps, never truncated; heading trait for the rotor (SP UX 3.8).
    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}
