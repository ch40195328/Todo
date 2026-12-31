import SwiftUI

/// Presents `RootViewModel.issueAlert` (O-5 evaluation variant, EX TSD 8.6) from its own passthrough
/// window above the app's window, so it shows above any open sheet (SP TSD 8.1). Touches outside the
/// alert fall through to the app.
struct DayEvaluationIssueAlertLayer: View {
    let viewModel: RootViewModel

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
            .background(TransientBarsWindowInstaller(content: DayEvaluationIssueAlertPresenter(viewModel: viewModel)))
    }
}

/// The overlay window's content: nothing visible, only the alert.
private struct DayEvaluationIssueAlertPresenter: View {
    let viewModel: RootViewModel

    var body: some View {
        Color.clear
            .ignoresSafeArea()
            .accessibilityHidden(true)
            .alert(
                viewModel.issueAlert?.title ?? "",
                isPresented: Binding(get: { viewModel.issueAlert != nil }, set: { _ in }),
                presenting: viewModel.issueAlert
            ) { _ in
                Button(viewModel.issueAlertRetryTitle) {
                    _Concurrency.Task { await viewModel.retryDayEvaluation() }
                }
                Button(viewModel.issueAlertDismissTitle, role: .cancel) {
                    _Concurrency.Task { await viewModel.dismissDayEvaluationIssue() }
                }
            } message: { alert in
                Text(alert.message)
            }
    }
}
