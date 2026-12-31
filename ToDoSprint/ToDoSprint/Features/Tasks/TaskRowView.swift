import SwiftUI

/// The shared task row, My Buckets variant (BT UX 2): the done button (44pt, `circle`, not on Next sprint
/// rows, AC-42), then the title in full, the meta line "2h · Firm · Due Thu 10 Jan" and the sprint badge
/// in a capsule (AC-29, AC-37). The text is one VoiceOver element; the done button is a separate one,
/// "Mark done, Call bank". At accessibility sizes the meta line and badge wrap; the done button stays
/// aligned with the first line of the title.
struct TaskRowView: View {
    let row: TaskRowDisplay
    /// Shown only when `row.canMarkDone`; nil hides the button (lists without row actions).
    var onMarkDone: (@MainActor () -> Void)? = nil
    /// Row tap (opens the editor); nil makes the text inert.
    var onOpen: (@MainActor () -> Void)? = nil
    /// The done button is disabled while its call runs.
    var isMarkDoneDisabled = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if row.canMarkDone, let onMarkDone {
                Button(action: onMarkDone) {
                    Text(Image(systemName: "circle"))
                        .font(.title3)
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.borderless)
                .disabled(isMarkDoneDisabled)
                .accessibilityLabel(TaskRowCopy.markDoneLabel(title: row.title))
                .accessibilityIdentifier("taskRow.done")
            }
            if let onOpen {
                Button(action: onOpen) { rowText }
                    .buttonStyle(.plain)
            } else {
                rowText
            }
        }
    }

    private var rowText: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(row.title)
                .font(.body)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Text(row.metaText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if let badge = row.badgeText {
                Text(badge)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(.fill.tertiary, in: .capsule)
                    .accessibilityIdentifier("taskRow.badge")
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.accessibilityLabel)
        .accessibilityAddTraits(onOpen == nil ? [] : .isButton)
    }
}

/// Row control wording shared by the lists (BT UX 2; APP-FLOW: repeated per-row buttons include the title).
enum TaskRowCopy {
    /// "Mark done, Call bank".
    static func markDoneLabel(title: String) -> String {
        "Mark done, \(title)"
    }

    static let markDoneTitle = "Mark done"
    static let editTitle = "Edit"
    static let deleteTitle = "Delete"
    /// The context-menu submenu "Add to sprint…" (BT UX 4).
    static let addToSprintMenuTitle = "Add to sprint…"
}
