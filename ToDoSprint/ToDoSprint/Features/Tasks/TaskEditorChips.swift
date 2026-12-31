import SwiftUI

/// The S-05 chip row: Effort, Deadline, Bucket (BT UX 6 item 3). Bordered glass, at least 44pt,
/// wrapping onto several lines when they do not fit (large text sizes).
struct TaskEditorChips: View {
    let viewModel: TaskEditorViewModel

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { chips }
            VStack(alignment: .leading, spacing: 8) { chips }
        }
    }

    @ViewBuilder
    private var chips: some View {
        effortChip
        // S-12 shows the saved deadline and bucket as labelled rows instead (EX AC-40).
        if viewModel.isDeadlineEditable {
            deadlineChip
        }
        if viewModel.isBucketEditable, !viewModel.isNewBucketNameShown {
            bucketChip
        }
    }

    private var effortChip: some View {
        Menu {
            Picker(selection: effortBinding) {
                ForEach(viewModel.effortOptions) { option in
                    Text(option.title)
                        .accessibilityLabel(option.accessibilityLabel)
                        .tag(option.effort)
                }
            } label: {
                EmptyView()
            }
            .pickerStyle(.inline)
        } label: {
            chipLabel(viewModel.effortChipText, symbol: "clock")
        }
        .buttonStyle(.glass)
        .accessibilityLabel(viewModel.effortChipAccessibilityLabel)
        .accessibilityHint(viewModel.chipHint)
        .accessibilityIdentifier("taskEditor.effortChip")
    }

    private var deadlineChip: some View {
        Button(action: viewModel.toggleDeadlineSection) {
            chipLabel(viewModel.deadlineChipText, symbol: "calendar")
        }
        .buttonStyle(.glass)
        .accessibilityLabel(viewModel.deadlineChipAccessibilityLabel)
        .accessibilityValue(viewModel.deadlineChipAccessibilityValue)
        .accessibilityHint(viewModel.chipHint)
        .accessibilityIdentifier("taskEditor.deadlineChip")
    }

    private var bucketChip: some View {
        Menu {
            Picker(selection: bucketBinding) {
                ForEach(viewModel.bucketOptions) { option in
                    Text(option.name).tag(Optional(option.id))
                }
            } label: {
                EmptyView()
            }
            .pickerStyle(.inline)
        } label: {
            chipLabel(viewModel.bucketChipText, symbol: "folder")
        }
        .buttonStyle(.glass)
        .accessibilityLabel(viewModel.bucketChipAccessibilityLabel)
        .accessibilityHint(viewModel.chipHint)
        .accessibilityIdentifier("taskEditor.bucketChip")
    }

    private func chipLabel(_ text: String, symbol: String) -> some View {
        Label(text, systemImage: symbol)
            .fixedSize(horizontal: false, vertical: true)
            .frame(minHeight: 44)
    }

    private var effortBinding: Binding<Effort> {
        Binding(get: { viewModel.effort }, set: { viewModel.selectEffort($0) })
    }

    private var bucketBinding: Binding<BucketID?> {
        Binding(
            get: { viewModel.bucketID },
            set: { newValue in
                if let newValue { viewModel.selectBucket(newValue) }
            }
        )
    }
}
