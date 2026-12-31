import SwiftUI

/// S-10 Expired, pushed from S-07 (EX UX 4). Rows most overdue first; no trailing toolbar items, no
/// selection mode. Pops itself when the list empties, also when S-10 is not in front (EX AC-34). The
/// sheets come in as builder closures (PATTERNS 7); they run inside `body` and must not do real work.
struct ExpiredListView: View {
    @State private var viewModel: ExpiredListViewModel
    @Environment(\.dismiss) private var dismiss
    private let extendBuilder: @MainActor (TaskID, ExtendHost) -> AnyView
    private let detailsBuilder: @MainActor (TaskID) -> AnyView

    init(
        viewModel: ExpiredListViewModel,
        extendBuilder: @escaping @MainActor (TaskID, ExtendHost) -> AnyView,
        detailsBuilder: @escaping @MainActor (TaskID) -> AnyView
    ) {
        _viewModel = State(initialValue: viewModel)
        self.extendBuilder = extendBuilder
        self.detailsBuilder = detailsBuilder
    }

    var body: some View {
        List {
            Section {
                if case .rows(let rows) = viewModel.state {
                    ForEach(rows) { row in
                        ExpiredTaskRowView(row: row, viewModel: viewModel)
                    }
                }
            } header: {
                Text(viewModel.caption)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .textCase(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.large)
        .sheet(item: $viewModel.presented) { sheet in
            sheetContent(sheet)
        }
        .alert(
            viewModel.alert?.title ?? "",
            isPresented: Binding(get: { viewModel.alert != nil }, set: { _ in }),
            presenting: viewModel.alert
        ) { _ in
            Button("Try Again") { _Concurrency.Task { await viewModel.retryAfterAlert() } }
            Button("OK", role: .cancel) { viewModel.dismissAlert() }
        } message: { alert in
            Text(alert.message)
        }
        .onChange(of: viewModel.state) { _, state in
            // The pop calls nothing (EX AC-47); a bar on the overlay stays.
            if state == .emptied { dismiss() }
        }
        .onChange(of: viewModel.announcement) { _, announcement in
            guard let announcement else { return }
            AccessibilityNotification.Announcement(announcement).post()
            viewModel.announcementPosted()
        }
        .task { await viewModel.load() }
    }

    @ViewBuilder
    private func sheetContent(_ sheet: ExpiredSheet) -> some View {
        switch sheet {
        case .extend(let taskID):
            NavigationStack {
                extendBuilder(taskID, ExtendHost(
                    presentation: .sheet,
                    beforeApply: nil,
                    finish: { viewModel.presented = nil }
                ))
            }
            .presentationDetents([.medium, .large])
        case .details(let taskID):
            detailsBuilder(taskID)
        }
    }
}
