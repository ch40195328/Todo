import SwiftUI

/// One S-08 task row with its actions (BT UX 4 "Interactions on a task row"): the done button (not on
/// Next sprint rows, AC-42); leading swipe "Add to sprint" (no sprint only, O-3, AC-38) and trailing
/// swipe "Delete" (no question, AC-15), both with full swipe off; a context menu with "Edit",
/// "Mark done", the "Add to sprint…" submenu and "Delete"; row tap opens S-05 in edit mode.
struct BucketDetailTaskRow: View {
    let row: TaskRowDisplay
    let viewModel: BucketDetailViewModel

    var body: some View {
        TaskRowView(
            row: row,
            onMarkDone: { run { await viewModel.markDone(row.id) } },
            onOpen: { viewModel.openTask(row.id) },
            isMarkDoneDisabled: viewModel.inFlight.contains(row.id)
        )
        .swipeActions(edge: .leading, allowsFullSwipe: false) {
            if row.canAddToSprint {
                Button {
                    viewModel.choosePullIn(for: row.id)
                } label: {
                    Label(AddToSprintDialogCopy.title, systemImage: "text.badge.plus")
                }
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                run { await viewModel.delete(row.id) }
            } label: {
                Label(TaskRowCopy.deleteTitle, systemImage: "trash")
            }
        }
        .contextMenu { contextMenu }
        // Swipe actions are exposed as custom actions by the system; these add the rest (BT UX 2).
        .accessibilityActions {
            if row.canMarkDone {
                Button(TaskRowCopy.markDoneTitle) { run { await viewModel.markDone(row.id) } }
            }
            Button(TaskRowCopy.editTitle) { viewModel.openTask(row.id) }
        }
        .accessibilityIdentifier("bucketDetail.row")
    }

    @ViewBuilder
    private var contextMenu: some View {
        Button {
            viewModel.openTask(row.id)
        } label: {
            Label(TaskRowCopy.editTitle, systemImage: "pencil")
        }
        if row.canMarkDone {
            Button {
                run { await viewModel.markDone(row.id) }
            } label: {
                Label(TaskRowCopy.markDoneTitle, systemImage: "checkmark.circle")
            }
        }
        if row.canAddToSprint {
            Menu {
                Button(AddToSprintDialogCopy.thisSprintTitle) {
                    run { await viewModel.addToSprint(row.id, slot: .thisSprint) }
                }
                Button(AddToSprintDialogCopy.nextSprintTitle) {
                    run { await viewModel.addToSprint(row.id, slot: .nextSprint) }
                }
            } label: {
                Label(TaskRowCopy.addToSprintMenuTitle, systemImage: "text.badge.plus")
            }
        }
        Button(role: .destructive) {
            run { await viewModel.delete(row.id) }
        } label: {
            Label(TaskRowCopy.deleteTitle, systemImage: "trash")
        }
    }

    private func run(_ intent: @escaping @MainActor () async -> Void) {
        _Concurrency.Task { await intent() }
    }
}
