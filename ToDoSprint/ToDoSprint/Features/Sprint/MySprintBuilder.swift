import SwiftUI

/// Builds S-02 from its feature protocol only; the sheets come in as closures built by the composition
/// root, so `MySprintViewModel` sees only its protocol (PATTERNS 7, TSD SP 7). Iteration 2 subset:
/// no settings or wrap-up builders yet.
@MainActor
struct MySprintBuilder {
    private let interactor: any MySprintInteractor
    private let taskEditor: @MainActor (TaskEditorLaunch) -> AnyView
    private let addTasks: @MainActor () -> AnyView

    /// `taskEditor`: S-05 (new with origin `.mySprint`, or edit). `addTasks`: S-04, My Sprint variant.
    init(
        interactor: any MySprintInteractor,
        taskEditor: @escaping @MainActor (TaskEditorLaunch) -> AnyView,
        addTasks: @escaping @MainActor () -> AnyView
    ) {
        self.interactor = interactor
        self.taskEditor = taskEditor
        self.addTasks = addTasks
    }

    func build() -> MySprintView {
        MySprintView(
            viewModel: MySprintViewModel(interactor: interactor),
            taskEditor: taskEditor,
            addTasks: addTasks
        )
    }
}
