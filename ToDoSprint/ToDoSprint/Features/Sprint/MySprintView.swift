import SwiftUI

/// S-02: large title "My Sprint", the toolbar ("Add existing tasks", "+", More with the one "Plan"
/// entry), the list (with the wrap-up card) and its sheets.
/// The sheets come in as builder closures (PATTERNS 7); they run inside `body` and must not do real work.
/// No Sprint settings entry yet.
struct MySprintView: View {
    /// Owned as state so a rebuilt View keeps its loaded display.
    @State private var viewModel: MySprintViewModel
    private let taskEditor: @MainActor (TaskEditorLaunch) -> AnyView
    private let addTasks: @MainActor () -> AnyView
    private let wrapUp: @MainActor (WrapUpLaunch, @escaping @MainActor () -> Void) -> AnyView

    init(
        viewModel: MySprintViewModel,
        taskEditor: @escaping @MainActor (TaskEditorLaunch) -> AnyView,
        addTasks: @escaping @MainActor () -> AnyView,
        wrapUp: @escaping @MainActor (WrapUpLaunch, @escaping @MainActor () -> Void) -> AnyView
    ) {
        _viewModel = State(initialValue: viewModel)
        self.taskEditor = taskEditor
        self.addTasks = addTasks
        self.wrapUp = wrapUp
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(viewModel.title)
                .navigationBarTitleDisplayMode(.large)
                .toolbar { toolbar }
        }
        .sheet(item: $viewModel.presented) { sheet in
            if case .wrapUp(let launch) = sheet {
                wrapUp(launch) { viewModel.presented = nil }
            } else if let launch = viewModel.editorLaunch(for: sheet) {
                taskEditor(launch)
            } else {
                addTasks()
            }
        }
        .alert(
            viewModel.alert?.title ?? "",
            isPresented: Binding(get: { viewModel.alert != nil }, set: { _ in }),
            presenting: viewModel.alert
        ) { _ in
            Button(viewModel.alertRetryTitle) { _Concurrency.Task { await viewModel.retryAfterAlert() } }
            Button(viewModel.alertDismissTitle, role: .cancel) { viewModel.dismissAlert() }
        } message: { alert in
            Text(alert.message)
        }
        .onChange(of: viewModel.announcement) { _, announcement in
            if let announcement {
                AccessibilityNotification.Announcement(announcement.text).post()
            }
        }
        .task { await viewModel.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            List {}
                .listStyle(.insetGrouped)
        case .loaded(let display):
            MySprintListView(display: display, viewModel: viewModel)
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button {
                viewModel.addExisting()
            } label: {
                Label(viewModel.addExistingTitle, systemImage: "text.badge.plus")
            }
            .accessibilityIdentifier("mySprint.addExisting")
            Button {
                viewModel.newTask()
            } label: {
                Label(viewModel.newTaskTitle, systemImage: "plus")
            }
            .accessibilityIdentifier("mySprint.newTask")
            Menu {
                Button(viewModel.planMenuTitle) { viewModel.openPlanning() }
                    .accessibilityIdentifier("mySprint.more.plan")
            } label: {
                Label(viewModel.moreMenuTitle, systemImage: "ellipsis")
            }
            .accessibilityIdentifier("mySprint.more")
        }
    }
}
