import SwiftUI

/// The inline deadline section of S-05 (BT UX 6 item 4): "Firm" / "Soft" / "Someday", the Firm
/// footer while Firm or Soft is chosen, and the calendar with no day preselected. Someday hides
/// the calendar and clears the date (AC-10, AC-11).
struct TaskEditorDeadlineSection: View {
    let viewModel: TaskEditorViewModel

    var body: some View {
        Section {
            Picker(viewModel.deadlineKindLabel, selection: kindBinding) {
                ForEach(viewModel.deadlineKindOptions, id: \.kind) { option in
                    Text(option.title).tag(option.kind)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("taskEditor.deadlineKind")
            if let footer = viewModel.deadlineFooterText {
                Text(footer)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("taskEditor.deadlineFooter")
            }
            if viewModel.deadlineKind != .someday {
                VStack(alignment: .leading, spacing: 8) {
                    Text(viewModel.pickADateTitle)
                        .font(.subheadline)
                    DeadlineCalendarView(
                        selectedDay: viewModel.deadlineDay,
                        lowerBound: viewModel.calendarLowerBound,
                        locale: viewModel.locale,
                        onSelect: { viewModel.selectDeadlineDay($0) }
                    )
                    .accessibilityIdentifier("taskEditor.calendar")
                }
            }
        } footer: {
            if let message = viewModel.deadlineMessage {
                Text(message)
                    .accessibilityIdentifier("taskEditor.deadlineMessage")
            }
        }
    }

    private var kindBinding: Binding<DeadlineKind> {
        Binding(get: { viewModel.deadlineKind }, set: { viewModel.selectDeadlineKind($0) })
    }
}
