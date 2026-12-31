import SwiftUI

/// The edit-mode buttons of S-05 (BT UX 6 item 6): full-width rows at least 44pt tall; "Add to sprint"
/// is an inline `Menu` with the two slots so no dialog stacks on the sheet (O-3); "Delete" uses the
/// destructive role. Each runs through the ViewModel, which saves unsaved edits first.
struct TaskEditorActionsSection: View {
    let viewModel: TaskEditorViewModel

    var body: some View {
        Section {
            ForEach(viewModel.actions) { action in
                if let command = action.action.command {
                    Button(role: action.isDestructive ? .destructive : nil) {
                        run(command)
                    } label: {
                        rowLabel(action.title)
                    }
                    .accessibilityLabel(action.accessibilityLabel)
                    .accessibilityIdentifier("taskEditor.action.\(action.title)")
                } else if action.action == .extend {
                    Button(action: viewModel.openExtend) {
                        rowLabel(action.title)
                    }
                    .accessibilityLabel(action.accessibilityLabel)
                    .accessibilityIdentifier("taskEditor.action.extend")
                } else {
                    addToSprintMenu(action)
                }
            }
        }
        .disabled(viewModel.isSaving)
    }

    private func addToSprintMenu(_ action: EditorActionDisplay) -> some View {
        Menu {
            ForEach(viewModel.addToSprintChoices, id: \.slot) { choice in
                Button(choice.title) { run(.addToSprint(choice.slot)) }
            }
        } label: {
            rowLabel(action.title)
        }
        .accessibilityLabel(action.accessibilityLabel)
        .accessibilityIdentifier("taskEditor.action.addToSprint")
    }

    private func rowLabel(_ title: String) -> some View {
        Text(title)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
    }

    private func run(_ command: EditorCommand) {
        _Concurrency.Task { await viewModel.run(command) }
    }
}
