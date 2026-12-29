import SwiftUI

/// One S-01 length row: a button with the text leading and a checkmark trailing on the selected row.
struct OnboardingLengthRow: View {
    let row: LengthRowDisplay
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                Text(row.title)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if row.isSelected {
                    Image(systemName: "checkmark")
                        .fontWeight(.semibold)
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(row.accessibilityLabel)
        .accessibilityAddTraits(row.isSelected ? .isSelected : [])
        .accessibilityIdentifier("onboarding.length.\(row.length.weeks)")
    }
}
