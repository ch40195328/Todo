import SwiftUI

/// One S-03a row (SC UX 2.3): title, meta line, then the three choices as equal borderless text
/// buttons with one style, side by side, stacking in the same order when they do not fit (always at
/// accessibility sizes). The row itself has no tap, swipe or context menu (AC-37); its only custom
/// actions are the three choices. Nothing is preselected or emphasised (AC-28). Track A.
struct SprintCheckRowView: View {
    let row: SprintCheckRowDisplay
    let choose: @MainActor (SprintCheckChoice) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text(row.title)
                    .font(.body)
                    .fixedSize(horizontal: false, vertical: true)
                Text(row.metaText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(row.accessibilityLabel)
            .accessibilityActions {
                ForEach(row.choices, id: \.choice) { choice in
                    Button(choice.title) { choose(choice.choice) }
                }
            }
            choices
        }
        .disabled(row.isBusy)
        .accessibilityIdentifier("sprintCheck.row")
    }

    @ViewBuilder
    private var choices: some View {
        if dynamicTypeSize.isAccessibilitySize {
            stacked
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { buttons }
                stacked
            }
        }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 4) { buttons }
    }

    private var buttons: some View {
        ForEach(row.choices, id: \.choice) { choice in
            Button {
                choose(choice.choice)
            } label: {
                Text(choice.title)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(choice.accessibilityLabel)
            .accessibilityHint(choice.accessibilityHint)
            .accessibilityIdentifier("sprintCheck.choice.\(String(describing: choice.choice))")
        }
    }
}
