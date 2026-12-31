import SwiftUI

/// A My Sprint row (SP UX 3.3 to 3.5): the done button (This sprint), the checkmark (Done) or nothing
/// (Next sprint, AC-52); the title in full and the meta line; trailing swipe, context menu and VoiceOver
/// custom actions. Row tap opens the editor (D-3 A). Full swipe off.
struct MySprintRowView: View {
    let row: MySprintRowDisplay
    let viewModel: MySprintViewModel

    private var task: TaskRowDisplay { row.row }
    private var canSendBack: Bool { row.actions.contains(.sendBackToBucket) }
    private var hasDoneButton: Bool { task.canMarkDone || task.canMarkNotDone }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if hasDoneButton {
                doneButton
            }
            Button {
                viewModel.openTask(task.id)
            } label: {
                MySprintRowContent(row: task)
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(task.accessibilityLabel)
            .accessibilityAddTraits(.isButton)
            .accessibilityActions { customActions }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(viewModel.deleteActionTitle, systemImage: "trash", role: .destructive) { perform(viewModel.delete) }
            if canSendBack {
                Button(viewModel.sendBackActionTitle, systemImage: "arrow.uturn.backward") { perform(viewModel.sendBack) }
            }
        }
        .contextMenu { contextMenu }
        .accessibilityIdentifier("mySprint.row")
    }

    private var doneButton: some View {
        Button {
            perform(viewModel.toggleDone)
        } label: {
            Image(systemName: task.canMarkNotDone ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(task.canMarkNotDone ? Color.accentColor : Color.secondary)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .disabled(viewModel.inFlight.contains(task.id))
        .accessibilityLabel(viewModel.doneButtonLabel(for: task))
        .accessibilityIdentifier("mySprint.row.done")
    }

    @ViewBuilder
    private var contextMenu: some View {
        Button(viewModel.editActionTitle, systemImage: "pencil") { viewModel.openTask(task.id) }
        if task.canMarkDone {
            Button(viewModel.markDoneActionTitle, systemImage: "checkmark.circle") { perform(viewModel.toggleDone) }
        }
        if task.canMarkNotDone {
            Button(viewModel.markNotDoneActionTitle, systemImage: "circle") { perform(viewModel.toggleDone) }
        }
        if canSendBack {
            Button(viewModel.sendBackActionTitle, systemImage: "arrow.uturn.backward") { perform(viewModel.sendBack) }
        }
        Button(viewModel.deleteActionTitle, systemImage: "trash", role: .destructive) { perform(viewModel.delete) }
    }

    @ViewBuilder
    private var customActions: some View {
        if task.canMarkDone {
            Button(viewModel.markDoneActionTitle) { perform(viewModel.toggleDone) }
        }
        if task.canMarkNotDone {
            Button(viewModel.markNotDoneActionTitle) { perform(viewModel.toggleDone) }
        }
        if canSendBack {
            Button(viewModel.sendBackActionTitle) { perform(viewModel.sendBack) }
        }
        Button(viewModel.editActionTitle) { viewModel.openTask(task.id) }
        Button(viewModel.deleteActionTitle) { perform(viewModel.delete) }
    }

    private func perform(_ intent: @escaping @MainActor (TaskID) async -> Void) {
        let taskID = task.id
        _Concurrency.Task { await intent(taskID) }
    }
}

/// Title in full, then the meta line "2h · Firm · Due Thu 10 Jan · Work · Carried 2 times" (SP UX 3.3).
private struct MySprintRowContent: View {
    let row: TaskRowDisplay

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(row.title)
                .font(.body)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Text(row.metaText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
    }
}
