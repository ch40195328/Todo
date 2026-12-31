import SwiftUI

/// The S-12 read-only rows (DX-1; EX UX 6.1 item 4): plain labelled rows with the saved deadline (and
/// its "Due …" line) and the saved bucket. Static text: no chevron, no button trait, no hint (EX AC-40).
struct TaskEditorExpiredDetailsSection: View {
    let details: ExpiredDetailsDisplay

    var body: some View {
        Section {
            LabeledContent(details.deadlineRowTitle) {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(details.deadlineText)
                    Text(details.overdueText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(details.deadlineAccessibilityLabel)
            .accessibilityIdentifier("taskEditor.expired.deadline")
            LabeledContent(details.bucketRowTitle, value: details.bucketText)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(details.bucketAccessibilityLabel)
                .accessibilityIdentifier("taskEditor.expired.bucket")
        }
    }
}
