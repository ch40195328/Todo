import SwiftUI

/// "New task" and, when open tasks exist, "Add existing tasks" (SP UX 3.6, AC-18). Side by side at
/// standard sizes, stacked at accessibility sizes. Borderless, so they work inside a list row.
struct MySprintEmptyActions: View {
    let viewModel: MySprintViewModel
    let showsAddExisting: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 20))
        layout {
            Button(viewModel.newTaskTitle) { viewModel.newTask() }
                .frame(minHeight: 44)
                .accessibilityIdentifier("mySprint.empty.newTask")
            if showsAddExisting {
                Button(viewModel.addExistingTitle) { viewModel.addExisting() }
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("mySprint.empty.addExisting")
            }
        }
        .buttonStyle(.borderless)
    }
}
