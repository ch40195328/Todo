import SwiftUI

/// The S-04 list in multi-select editing mode (system selection circles), one section per bucket in
/// creation order, rows ordered as in buckets (SP UX 4.1). Each row is one VoiceOver element.
struct AddTasksPickerList: View {
    let viewModel: AddTasksPickerViewModel

    var body: some View {
        List(selection: selection) {
            ForEach(viewModel.sections) { section in
                Section {
                    ForEach(section.rows) { row in
                        AddTasksPickerRow(row: row)
                            .tag(row.id)
                    }
                } header: {
                    Text(section.title)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                }
            }
        }
        .listStyle(.insetGrouped)
        .environment(\.editMode, .constant(.active))
        .accessibilityIdentifier("picker.list")
    }

    /// The system list writes the whole set; each change is forwarded as a toggle.
    private var selection: Binding<Set<TaskID>> {
        Binding(
            get: { viewModel.selection },
            set: { newValue in
                for taskID in newValue.symmetricDifference(viewModel.selection) {
                    viewModel.toggle(taskID)
                }
            }
        )
    }
}

/// Title in full, then "3h · Soft · Due Wed 16 Jan · Home". No done button, no badge.
private struct AddTasksPickerRow: View {
    let row: TaskRowDisplay

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(row.title)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
            Text(row.metaText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.accessibilityLabel)
        .accessibilityIdentifier("picker.row")
    }
}
