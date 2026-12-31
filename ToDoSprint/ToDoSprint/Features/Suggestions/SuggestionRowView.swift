import SwiftUI

/// One suggestion (PL UX 4.3): title, meta line, then "Add" and "Skip" as equal borderless text buttons
/// side by side, stacked at accessibility sizes, "Add" first. The row itself is not tappable.
struct SuggestionRowView: View {
    let row: SuggestionRowDisplay
    let viewModel: PlanningViewModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(row.title)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
                Text(row.metaText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(row.accessibilityLabel)
            .accessibilityAction(named: viewModel.addTitle) { add() }
            .accessibilityAction(named: viewModel.skipTitle) { skip() }

            buttons
        }
        .padding(.vertical, 4)
    }

    @ViewBuilder
    private var buttons: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 0) { addButton; skipButton }
        } else {
            HStack(spacing: 24) { addButton; skipButton }
        }
    }

    private var addButton: some View {
        choice(viewModel.addTitle, label: row.addLabel, hint: row.addHint, identifier: "planning.add", action: add)
    }

    private var skipButton: some View {
        choice(viewModel.skipTitle, label: row.skipLabel, hint: row.skipHint, identifier: "planning.skip", action: skip)
    }

    private func choice(
        _ title: String,
        label: String,
        hint: String,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .frame(minHeight: 44)
                .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? .infinity : nil, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .disabled(row.isBusy)
        .accessibilityLabel(label)
        .accessibilityHint(hint)
        .accessibilityIdentifier(identifier)
    }

    private func add() {
        _Concurrency.Task { await viewModel.add(row.id) }
    }

    private func skip() {
        _Concurrency.Task { await viewModel.skip(row.id) }
    }
}
