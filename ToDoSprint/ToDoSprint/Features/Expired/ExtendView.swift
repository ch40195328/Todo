import SwiftUI

/// S-11 Extend, a sheet from S-10 (inside its own NavigationStack) or pushed inside S-12 (EX UX 5).
/// Layout: the task line (sheet only), the type control, then the quick options and "Choose a date"
/// with a calendar that has no day selected, or "Save as Someday". Calls `host.finish()` when the task
/// is no longer in Expired; pops back to S-12 when the save before the extension failed.
struct ExtendView: View {
    @State private var viewModel: ExtendViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: ExtendViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        Group {
            if case .ready(let display) = viewModel.state {
                ExtendForm(viewModel: viewModel, display: display)
            } else {
                Form {}
            }
        }
        .navigationTitle("Extend deadline")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if viewModel.host.presentation == .sheet {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: viewModel.cancel)
                        .accessibilityIdentifier("extend.cancel")
                }
            }
        }
        .alert(
            viewModel.alert?.title ?? "",
            isPresented: Binding(get: { viewModel.alert != nil }, set: { _ in }),
            presenting: viewModel.alert
        ) { _ in
            Button("Try Again") { _Concurrency.Task { await viewModel.retry() } }
            Button("OK", role: .cancel) { viewModel.dismissAlert() }
        } message: { alert in
            Text(alert.message)
        }
        .onChange(of: viewModel.state) { _, state in
            if state == .finished { viewModel.host.finish() }
        }
        .onChange(of: viewModel.returnToEditor) { _, shouldReturn in
            guard shouldReturn else { return }
            viewModel.returnedToEditor()
            dismiss()
        }
        .onChange(of: viewModel.inlineMessage) { _, message in
            if let message { AccessibilityNotification.Announcement(message).post() }
        }
        .task { await viewModel.load() }
    }
}
