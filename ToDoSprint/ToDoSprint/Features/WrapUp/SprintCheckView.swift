import SwiftUI

/// S-03a (SC UX 2.2 to 2.6): inline title "Wrap up this sprint", trailing "Close"; populated: header,
/// rows, footer and the bottom toolbar "Next: plan next sprint"; "Nothing left to decide." with the
/// in-content "Plan next sprint" and no bottom toolbar (SC-D2). "Close", "Next: plan next sprint" and
/// "Plan next sprint" are bound to `actions`. When the check stream ends (the sprint ended, or the clock
/// was set back before the check day), the sheet is closed through `actions.closeFlow` (decision of
/// 2026-12-28). Track A.
struct SprintCheckView: View {
    @State private var viewModel: SprintCheckViewModel
    private let actions: WrapUpFlowActions

    init(viewModel: SprintCheckViewModel, actions: WrapUpFlowActions) {
        _viewModel = State(initialValue: viewModel)
        self.actions = actions
    }

    var body: some View {
        content
            .navigationTitle(SprintCheckDisplayMapper.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(SprintCheckDisplayMapper.closeTitle, role: .close) { actions.closeFlow() }
                        .accessibilityIdentifier("sprintCheck.close")
                }
                if case .populated(let display) = viewModel.state {
                    ToolbarItem(placement: .bottomBar) {
                        Button(display.nextButtonTitle) { actions.pushPlanningNextSprint() }
                            .frame(maxWidth: .infinity)
                            .accessibilityHint(display.nextButtonHint)
                            .accessibilityIdentifier("sprintCheck.next")
                    }
                }
            }
            .alert(
                viewModel.alert?.title ?? "",
                isPresented: Binding(get: { viewModel.alert != nil }, set: { _ in }),
                presenting: viewModel.alert
            ) { _ in
                Button(SprintCheckDisplayMapper.alertRetryTitle) { _Concurrency.Task { await viewModel.retryAfterAlert() } }
                Button(SprintCheckDisplayMapper.alertDismissTitle, role: .cancel) { viewModel.dismissAlert() }
            } message: { alert in
                Text(alert.message)
            }
            .onChange(of: viewModel.announcement) { _, announcement in
                if let announcement { AccessibilityNotification.Announcement(announcement).post() }
            }
            .onChange(of: viewModel.state) { _, state in
                if state == .ended { actions.closeFlow() }
            }
            .task { await viewModel.start() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading, .ended:
            List {}
                .listStyle(.insetGrouped)
        case .populated(let display):
            populated(display)
        case .nothingLeft(let display):
            ContentUnavailableView {
                Label(display.title, systemImage: "checkmark.circle")
                    .accessibilityAddTraits(.isHeader)
            } actions: {
                Button(display.planButtonTitle) { actions.pushPlanningNextSprint() }
                    .buttonStyle(.borderless)
                    .accessibilityHint(display.planButtonHint)
                    .accessibilityIdentifier("sprintCheck.planNextSprint")
            }
            .accessibilityIdentifier("sprintCheck.nothingLeft")
        }
    }

    private func populated(_ display: SprintCheckDisplay) -> some View {
        List {
            Section {
                ForEach(display.rows) { row in
                    SprintCheckRowView(row: row) { choice in
                        _Concurrency.Task { await viewModel.choose(choice, for: row.id) }
                    }
                }
            } header: {
                Text(display.headerText)
                    .textCase(nil)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            } footer: {
                Text(display.footerText)
                    .font(.footnote)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .listStyle(.insetGrouped)
        .animation(.default, value: display.rows)
    }
}
