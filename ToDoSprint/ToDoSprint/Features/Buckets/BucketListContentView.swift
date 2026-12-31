import SwiftUI

/// The S-07 list: the Expired row first when it holds tasks (EX AC-38), bucket rows in creation order,
/// then the first-task invitation (AC-17).
/// A newly created row is briefly highlighted and receives VoiceOver focus (DP-1 A).
struct BucketListContentView: View {
    let display: BucketListDisplay
    let viewModel: BucketListViewModel

    @AccessibilityFocusState private var focusedRow: BucketID?

    var body: some View {
        List {
            Section {
                if let expiredRow = display.expiredRow {
                    ExpiredBucketRow(row: expiredRow)
                }
                ForEach(display.rows) { row in
                    bucketRow(row)
                }
            }
            if let invitation = display.firstTaskInvitation {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(invitation)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        Button("New task") { viewModel.newTask() }
                            .buttonStyle(.borderless)
                            .frame(minHeight: 44)
                            .accessibilityIdentifier("bucketList.invitation.newTask")
                    }
                    .listRowBackground(Color.clear)
                }
            }
        }
        .listStyle(.insetGrouped)
        .task(id: viewModel.highlightedBucketID) { await highlight(viewModel.highlightedBucketID) }
    }

    private func bucketRow(_ row: BucketRowDisplay) -> some View {
        NavigationLink(value: row.id) {
            BucketListRow(row: row)
        }
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            Button("Rename") { viewModel.rename(row.id) }
                .tint(.accentColor)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            // Not the destructive role: the row must stay until O-4 is confirmed.
            Button("Delete") { requestDelete(row.id) }
                .tint(.red)
        }
        .contextMenu {
            Button("Rename bucket") { viewModel.rename(row.id) }
            Button("Delete bucket", role: .destructive) { requestDelete(row.id) }
        }
        .accessibilityAction(named: "Rename bucket") { viewModel.rename(row.id) }
        .accessibilityAction(named: "Delete bucket") { requestDelete(row.id) }
        .accessibilityFocused($focusedRow, equals: row.id)
        .accessibilityIdentifier("bucketList.row.\(row.name)")
        .listRowBackground(row.id == viewModel.highlightedBucketID ? Color(uiColor: .systemFill) : nil)
        .animation(.easeOut(duration: 0.35), value: viewModel.highlightedBucketID)
    }

    private func requestDelete(_ bucketID: BucketID) {
        _Concurrency.Task { await viewModel.requestDelete(bucketID) }
    }

    /// Waits for the new row to arrive, moves VoiceOver focus to it, then ends the highlight.
    private func highlight(_ bucketID: BucketID?) async {
        guard let bucketID else { return }
        var attempts = 0
        while !rowIsListed(bucketID), attempts < 20 {
            attempts += 1
            try? await _Concurrency.Task.sleep(for: .milliseconds(50))
        }
        focusedRow = bucketID
        do {
            try await _Concurrency.Task.sleep(for: .seconds(1.5))
        } catch {
            return
        }
        viewModel.highlightEnded()
    }

    /// Reads the ViewModel, not `display`: a running task keeps the View value it started with.
    private func rowIsListed(_ bucketID: BucketID) -> Bool {
        guard case .loaded(let current) = viewModel.state else { return false }
        return current.rows.contains { $0.id == bucketID }
    }
}
