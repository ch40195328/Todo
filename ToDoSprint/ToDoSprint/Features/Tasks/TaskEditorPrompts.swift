import SwiftUI

/// A field footer: the validation message on the first line, the character counter trailing on the
/// next (DP-3 B). The counter is hidden from VoiceOver here; the field's value carries it.
struct TaskEditorFieldFooter: View {
    let message: String?
    let counter: String?

    var body: some View {
        if message != nil || counter != nil {
            VStack(alignment: .leading, spacing: 2) {
                if let message {
                    Text(message)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("taskEditor.fieldMessage")
                }
                if let counter {
                    Text(counter)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .accessibilityHidden(true)
                        .accessibilityIdentifier("taskEditor.counter")
                }
            }
        }
    }
}

/// O-5 "Couldn't save" (text variant) and O-7 "Discard this task?" / "Discard your changes?".
struct TaskEditorPrompts: ViewModifier {
    let viewModel: TaskEditorViewModel

    func body(content: Content) -> some View {
        content
            .alert(
                viewModel.alert?.title ?? "",
                isPresented: Binding(
                    get: { viewModel.alert != nil },
                    set: { isPresented in if !isPresented { viewModel.dismissAlert() } }
                ),
                presenting: viewModel.alert
            ) { _ in
                Button(viewModel.alertRetryTitle) {
                    _Concurrency.Task { await viewModel.retryAfterAlert() }
                }
                Button(viewModel.alertDismissTitle, role: .cancel) { viewModel.dismissAlert() }
            } message: { alert in
                Text(alert.message)
            }
            .confirmationDialog(
                viewModel.discardPrompt?.title ?? "",
                isPresented: Binding(
                    get: { viewModel.discardPrompt != nil },
                    set: { isPresented in if !isPresented { viewModel.keepEditing() } }
                ),
                titleVisibility: .visible,
                presenting: viewModel.discardPrompt
            ) { prompt in
                Button(prompt.discardTitle, role: .destructive) { viewModel.confirmDiscard() }
                // No `.cancel` role: iOS 26 shows the dialog as a popover and drops a cancel-role button
                // (only a "dismiss popup" region stays), so "Keep Editing" would not be visible (O-7).
                // Tapping outside still ends the prompt through the binding, which also calls keepEditing().
                Button(prompt.keepEditingTitle) { viewModel.keepEditing() }
            }
    }
}
