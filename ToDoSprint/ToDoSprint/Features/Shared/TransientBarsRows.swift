import SwiftUI

/// One O-1 toast: the message wraps fully (titles never truncate) and "Undo" is a system button at
/// least 44pt; at accessibility sizes the button moves below the text (APP-FLOW app-wide accessibility).
struct UndoToastView: View {
    let viewModel: TransientBarsViewModel
    let toast: UndoToastDisplay

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { content }
            VStack(alignment: .leading, spacing: 8) { content }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .modifier(TransientBarBackground())
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("transientBars.toast")
    }

    @ViewBuilder
    private var content: some View {
        Text(toast.message)
            .font(.subheadline)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        Button(viewModel.undoTitle) {
            _Concurrency.Task { await viewModel.undo(toast.id) }
        }
        .font(.subheadline.weight(.semibold))
        .frame(minWidth: 44, minHeight: 44)
        .disabled(viewModel.inFlight.contains(toast.id))
        .accessibilityLabel(viewModel.undoAccessibilityLabel(for: toast))
        .accessibilityIdentifier("transientBars.undo")
    }
}

/// The O-2 bar: message and "Add to this sprint" (at least 44pt). Swipe down dismisses it; VoiceOver
/// users dismiss it with the escape gesture.
struct SprintOfferBarView: View {
    let viewModel: TransientBarsViewModel
    let offer: SprintOfferDisplay

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { content }
            VStack(alignment: .leading, spacing: 8) { content }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .modifier(TransientBarBackground())
        .gesture(DragGesture(minimumDistance: 12).onEnded { value in
            if value.translation.height > 24 { dismiss() }
        })
        .accessibilityElement(children: .contain)
        .accessibilityAction(.escape) { dismiss() }
        .accessibilityIdentifier("transientBars.offer")
    }

    @ViewBuilder
    private var content: some View {
        Text(offer.message)
            .font(.subheadline)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        Button(offer.buttonTitle) {
            _Concurrency.Task { await viewModel.accept(offer.id) }
        }
        .font(.subheadline.weight(.semibold))
        .frame(minHeight: 44)
        .disabled(viewModel.inFlight.contains(offer.id))
        .accessibilityIdentifier("transientBars.offer.add")
    }

    private func dismiss() {
        _Concurrency.Task { await viewModel.dismiss(offer.id) }
    }
}

/// System glass; with Reduce Transparency an opaque grouped background with a separator outline
/// (APP-FLOW app-wide accessibility). Glass only for transient bars, never content rows.
struct TransientBarBackground: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(Color(.secondarySystemGroupedBackground), in: shape)
                .overlay(shape.stroke(Color(.separator)))
        } else {
            content.glassEffect(.regular, in: shape)
        }
    }
}
