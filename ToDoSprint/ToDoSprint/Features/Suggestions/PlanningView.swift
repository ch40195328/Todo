import SwiftUI

/// S-03b (PL UX 4): range and total as list content, Add and Skip as equal text buttons, bottom toolbar
/// "Add other tasks" pushing the picker from `pickerBuilder` with the planned slot fixed. Hosted in the
/// S-03 container's stack; the container owns the sheet and its dismissal.
struct PlanningView: View {
    @State private var viewModel: PlanningViewModel
    /// Slot and `onAdded` (`PlanningViewModel.pickerDidAdd(count:)`).
    private let pickerBuilder: @MainActor (SprintSlot, @escaping @MainActor (Int) -> Void) -> AnyView
    private let closeFlow: @MainActor () -> Void

    init(
        viewModel: PlanningViewModel,
        pickerBuilder: @escaping @MainActor (SprintSlot, @escaping @MainActor (Int) -> Void) -> AnyView,
        closeFlow: @escaping @MainActor () -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.pickerBuilder = pickerBuilder
        self.closeFlow = closeFlow
    }

    var body: some View {
        content
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .navigationDestination(isPresented: $viewModel.isPickerPresented) { picker }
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
            .onChange(of: viewModel.pendingAnnouncement) { _, announcement in
                guard let announcement else { return }
                AccessibilityNotification.Announcement(announcement).post()
                viewModel.announcementPosted()
            }
            .task { await viewModel.start() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded(let display):
            if case .noTasks(let message) = display.content {
                ContentUnavailableView {
                    Label(message, systemImage: viewModel.noTasksSymbol)
                }
                .accessibilityIdentifier("planning.noTasks")
            } else {
                PlanningListView(display: display, viewModel: viewModel)
            }
        case .ended:
            Color.clear
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button(viewModel.closeTitle, role: .close) { closeFlow() }
                .accessibilityIdentifier("planning.close")
        }
        if case .loaded(let display) = viewModel.state, display.showsAddOtherTasks {
            ToolbarItem(placement: .bottomBar) {
                Button {
                    viewModel.addOtherTasks()
                } label: {
                    Label(viewModel.addOtherTasksTitle, systemImage: viewModel.addOtherTasksSymbol)
                        .labelStyle(.titleAndIcon)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderless)
                .accessibilityHint(viewModel.addOtherTasksHint)
                .accessibilityIdentifier("planning.addOtherTasks")
            }
        }
    }

    @ViewBuilder
    private var picker: some View {
        if case .loaded(let display) = viewModel.state {
            pickerBuilder(display.pickerSlot) { [viewModel] count in viewModel.pickerDidAdd(count: count) }
        }
    }
}
