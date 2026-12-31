import SwiftUI

/// One S-10 row (EX UX 2, 4.2): the done button, the title, the overdue label and the meta line in the
/// secondary colour, plain text only (EX AC-5, AC-22). Leading swipe "Extend", trailing swipe "Delete"
/// with a neutral tint and no destructive role, both with full swipe off; a context menu "Extend…",
/// "Edit", "Mark done", "Delete"; row tap opens S-12. No "Add to sprint" (EX AC-30).
struct ExpiredTaskRowView: View {
    let row: ExpiredTaskRowDisplay
    let viewModel: ExpiredListViewModel

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Button {
                run { await viewModel.markDone(row.id) }
            } label: {
                Image(systemName: "circle")
                    .font(.title3)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .disabled(viewModel.inFlight.contains(row.id))
            .accessibilityLabel(row.markDoneLabel)
            .accessibilityIdentifier("expired.row.markDone")

            Button { viewModel.openDetails(row.id) } label: { text }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(row.accessibilityLabel)
        }
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            Button { viewModel.extend(row.id) } label: {
                Label("Extend", systemImage: "calendar.badge.plus")
            }
            .tint(.accentColor)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button { run { await viewModel.delete(row.id) } } label: {
                Label("Delete", systemImage: "trash")
            }
            .tint(.gray)
        }
        .contextMenu { menu }
        .accessibilityActions { menu }
        .accessibilityIdentifier("expired.row")
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(row.title)
                .font(.body)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Text(row.overdueText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(row.metaText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
    }

    /// The same set as the VoiceOver custom actions, in order (EX UX 2).
    @ViewBuilder
    private var menu: some View {
        Button { viewModel.extend(row.id) } label: {
            Label("Extend…", systemImage: "calendar.badge.plus")
        }
        .accessibilityLabel(row.extendLabel)
        Button { viewModel.openDetails(row.id) } label: {
            Label("Edit", systemImage: "pencil")
        }
        Button { run { await viewModel.markDone(row.id) } } label: {
            Label("Mark done", systemImage: "checkmark.circle")
        }
        Button { run { await viewModel.delete(row.id) } } label: {
            Label("Delete", systemImage: "trash")
        }
        .accessibilityLabel(row.deleteLabel)
    }

    private func run(_ intent: @escaping @MainActor () async -> Void) {
        _Concurrency.Task { await intent() }
    }
}
