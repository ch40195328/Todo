import SwiftUI

/// The S-07 Expired row (EX UX 3): "Expired" with the standard grey list badge and the disclosure
/// chevron; tap pushes S-10. No swipe, context menu, rename or delete (EX AC-21). Never red (EX AC-22).
struct ExpiredBucketRow: View {
    let row: ExpiredRowDisplay

    var body: some View {
        NavigationLink(value: ExpiredListDestination()) {
            Text("Expired")
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
        .badge(row.countBadge)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(row.accessibilityLabel)
        .accessibilityIdentifier("bucketList.expiredRow")
    }
}
