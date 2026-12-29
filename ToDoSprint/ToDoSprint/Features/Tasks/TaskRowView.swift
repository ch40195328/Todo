import SwiftUI

/// The shared task row, My Buckets variant (BT UX 2): title in full, then the meta line
/// "2h · Firm · Due Thu 10 Jan". One VoiceOver element. Iteration 1: no done button or badge.
struct TaskRowView: View {
    let row: TaskRowDisplay

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(row.title)
                .font(.body)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Text(row.metaText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.accessibilityLabel)
    }
}
