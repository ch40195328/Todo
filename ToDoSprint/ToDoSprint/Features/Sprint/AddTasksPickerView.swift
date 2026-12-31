import SwiftUI

/// S-04 Add tasks picker (sheet). SP UX 4: "Cancel", the pinned "This sprint / Next sprint" control,
/// the multi-select list grouped by bucket, "Add n tasks" in the bottom toolbar, and the empty states.
struct AddTasksPickerView: View {
    @State private var viewModel: AddTasksPickerViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: AddTasksPickerViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(viewModel.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { toolbar }
        }
        .alert(
            viewModel.alert?.title ?? "",
            isPresented: Binding(get: { viewModel.alert != nil }, set: { _ in }),
            presenting: viewModel.alert
        ) { _ in
            Button(viewModel.alertRetryTitle) { _Concurrency.Task { await viewModel.retryAfterAlert() } }
            Button(viewModel.alertDismissTitle, role: .cancel) { viewModel.dismissAlert() }
        } message: { alert in
            Text(alert.message)
        }
        .onChange(of: viewModel.didFinish) { _, finished in
            guard finished else { return }
            if let announcement = viewModel.announcement {
                AccessibilityNotification.Announcement(announcement).post()
            }
            dismiss()
        }
        .task { await viewModel.load() }
    }

    @ViewBuilder
    private var content: some View {
        if let emptyMessage = viewModel.emptyMessage {
            ContentUnavailableView {
                Label(emptyMessage, systemImage: viewModel.emptyStateSymbol)
            }
            .accessibilityIdentifier("picker.emptyState")
        } else {
            AddTasksPickerList(viewModel: viewModel)
                .safeAreaInset(edge: .top) { destination }
        }
    }

    /// The pinned segmented control (My Sprint) or the fixed-slot caption (planning).
    @ViewBuilder
    private var destination: some View {
        if viewModel.showsSegment {
            Picker(viewModel.segmentLabel, selection: Binding(get: { viewModel.slot }, set: { viewModel.setSlot($0) })) {
                Text(viewModel.thisSprintTitle).tag(SprintSlot.thisSprint)
                Text(viewModel.nextSprintTitle).tag(SprintSlot.nextSprint)
            }
            .pickerStyle(.segmented)
            .accessibilityLabel(viewModel.segmentLabel)
            .accessibilityIdentifier("picker.slot")
            .padding(.horizontal)
            .padding(.vertical, 8)
            .background(.bar)
        } else if let caption = viewModel.caption {
            Text(caption)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(.bar)
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(viewModel.emptyMessage == nil ? viewModel.cancelTitle : viewModel.closeTitle) {
                viewModel.cancel()
            }
            .accessibilityIdentifier("picker.cancel")
        }
        if viewModel.showsClose {
            ToolbarItem(placement: .confirmationAction) {
                Button(viewModel.closeTitle) { viewModel.close() }
            }
        }
        if viewModel.emptyMessage == nil {
            ToolbarItem(placement: .bottomBar) {
                Button {
                    _Concurrency.Task { await viewModel.add() }
                } label: {
                    Text(viewModel.buttonTitle)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glassProminent)
                .disabled(!viewModel.isAddEnabled)
                .accessibilityIdentifier("picker.add")
            }
        }
    }
}
