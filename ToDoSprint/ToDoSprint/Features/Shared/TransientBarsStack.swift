import SwiftUI

/// The bars, bottom-aligned just above the tab bar: the O-2 offer and the O-6 confirmation on top, then "2 more", then the
/// toasts with the newest nearest the bottom bar (APP-FLOW O-1, O-2; D-12 A). Fades with Reduce Motion.
struct TransientBarsStack: View {
    let viewModel: TransientBarsViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Clears the floating tab bar (APP-FLOW O-1 "just above the frontmost bottom bar").
    private let bottomBarClearance: CGFloat = 64

    var body: some View {
        VStack(spacing: 8) {
            Spacer(minLength: 0)
            if let offer = viewModel.offer {
                SprintOfferBarView(viewModel: viewModel, offer: offer)
                    .transition(transition)
            }
            if let confirmation = viewModel.confirmation {
                ExtendConfirmationBarView(viewModel: viewModel, confirmation: confirmation)
                    .transition(transition)
            }
            if viewModel.collapsedCount > 0 {
                Button(viewModel.collapsedText(count: viewModel.collapsedCount), action: viewModel.expandStack)
                    .font(.subheadline)
                    .frame(minWidth: 44, minHeight: 44)
                    .accessibilityIdentifier("transientBars.more")
            }
            ForEach(viewModel.toasts) { toast in
                UndoToastView(viewModel: viewModel, toast: toast)
                    .transition(transition)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, bottomBarClearance)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .snappy, value: viewModel.toasts)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .snappy, value: viewModel.offer)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .snappy, value: viewModel.confirmation)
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
    }

    private var transition: AnyTransition {
        reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity)
    }
}
