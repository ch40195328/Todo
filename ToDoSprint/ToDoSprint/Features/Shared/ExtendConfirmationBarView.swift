import SwiftUI

/// The O-6 extend confirmation (EX UX 7.3): one short glass bar, static text, no button, symbol or
/// colour; wraps at every size. Swipe down dismisses it early; a tap does nothing. Announced once by the
/// overlay; VoiceOver users dismiss it with the escape gesture.
struct ExtendConfirmationBarView: View {
    let viewModel: TransientBarsViewModel
    let confirmation: ExtendConfirmationDisplay

    var body: some View {
        Text(confirmation.message)
            .font(.subheadline)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .modifier(TransientBarBackground())
            .gesture(DragGesture(minimumDistance: 12).onEnded { value in
                if value.translation.height > 24 { dismiss() }
            })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(confirmation.accessibilityAnnouncement)
            .accessibilityAddTraits(.isStaticText)
            .accessibilityAction(.escape) { dismiss() }
            .accessibilityIdentifier("transientBars.extendConfirmation")
    }

    private func dismiss() {
        _Concurrency.Task { await viewModel.dismiss(confirmation.id) }
    }
}
