import SwiftUI

/// The wrap-up card in S-02, its own section directly below the header (PL UX 2.3, APP-FLOW 4.3).
/// Full: the main area and a trailing "Not now", two sibling buttons. Compact: one row with a chevron.
/// No symbol, colour or badge; not glass. Taps forward to the ViewModel. Track A.
struct WrapUpCardRow: View {
    let card: WrapUpCardDisplay
    let viewModel: MySprintViewModel

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Section {
            switch card.style {
            case .full: fullCard
            case .compact: compactRow
            }
        }
    }

    private var fullCard: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 8))
        return layout {
            Button { viewModel.openWrapUp() } label: { texts.frame(maxWidth: .infinity, alignment: .leading) }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(card.accessibilityLabel)
                .accessibilityHint(card.accessibilityHint)
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier("mySprint.wrapUpCard")
            Button(viewModel.notNowTitle) {
                _Concurrency.Task { await viewModel.dismissCard() }
            }
            .buttonStyle(.borderless)
            .frame(minWidth: 44, minHeight: 44)
            .accessibilityHint(card.notNowHint)
            .accessibilityIdentifier("mySprint.wrapUpCard.notNow")
        }
    }

    private var compactRow: some View {
        Button { viewModel.openWrapUp() } label: {
            HStack {
                texts.frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(card.accessibilityLabel)
        .accessibilityHint(card.accessibilityHint)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("mySprint.wrapUpCard.compact")
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(card.title)
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
            Text(card.detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .contentShape(Rectangle())
    }
}
