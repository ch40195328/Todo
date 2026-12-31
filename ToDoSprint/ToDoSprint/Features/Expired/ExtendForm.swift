import SwiftUI

/// The S-11 form content (EX UX 5.1). Quick options apply at once; "Save" is disabled until a day is
/// tapped; Someday swaps the date section for "Save as Someday".
struct ExtendForm: View {
    let viewModel: ExtendViewModel
    let display: ExtendDisplay

    var body: some View {
        Form {
            if let taskLine = display.taskLine {
                Section {
                    Text(taskLine)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(display.taskLineAccessibilityLabel ?? taskLine)
                }
            }
            Section {
                Picker("Deadline type", selection: kindBinding) {
                    Text(display.kindSegments[0]).tag(ExtendKindSelection.firm)
                    Text(display.kindSegments[1]).tag(ExtendKindSelection.soft)
                    Text(display.kindSegments[2]).tag(ExtendKindSelection.someday)
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("extend.kind")
            }
            if viewModel.kind == .someday {
                somedaySection
            } else {
                newDeadlineSection
            }
        }
        .disabled(viewModel.isApplying)
    }

    private var newDeadlineSection: some View {
        Section {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { quickOptions }
                VStack(spacing: 12) { quickOptions }
            }
            Button(action: viewModel.toggleCalendar) {
                Label(display.chooseDateTitle, systemImage: "calendar")
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
            .accessibilityValue(viewModel.isCalendarExpanded ? "expanded" : "collapsed")
            .accessibilityIdentifier("extend.chooseDate")
            if viewModel.isCalendarExpanded {
                DeadlineCalendarView(
                    selectedDay: viewModel.chosenDay,
                    lowerBound: display.calendarLowerBound,
                    locale: viewModel.locale,
                    onSelect: { viewModel.chooseDay($0) }
                )
                Button { run { await viewModel.saveChosenDay() } } label: {
                    Text(display.saveTitle).frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!display.isSaveEnabled)
                .accessibilityIdentifier("extend.save")
            }
        } header: {
            Text("New deadline")
        } footer: {
            Text(viewModel.inlineMessage ?? display.footerText)
        }
    }

    @ViewBuilder
    private var quickOptions: some View {
        quickOption(display.plusOneDay, identifier: "extend.plusOneDay") { await viewModel.extendByOneDay() }
        quickOption(display.plusOneWeek, identifier: "extend.plusOneWeek") { await viewModel.extendByOneWeek() }
    }

    private func quickOption(
        _ option: QuickOptionDisplay,
        identifier: String,
        action: @escaping @MainActor () async -> Void
    ) -> some View {
        Button { run(action) } label: {
            VStack(spacing: 2) {
                Text(option.title)
                Text(option.dateText).font(.subheadline)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel(option.accessibilityLabel)
        .accessibilityIdentifier(identifier)
    }

    private var somedaySection: some View {
        Section {
            Button { run { await viewModel.saveAsSomeday() } } label: {
                Text(display.somedayButtonTitle).frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityLabel("Save with no deadline")
            .accessibilityIdentifier("extend.someday")
        } footer: {
            Text(display.somedayFooterText)
        }
    }

    private var kindBinding: Binding<ExtendKindSelection> {
        Binding(get: { viewModel.kind }, set: { viewModel.selectKind($0) })
    }

    private func run(_ intent: @escaping @MainActor () async -> Void) {
        _Concurrency.Task { await intent() }
    }
}
