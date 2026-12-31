import SwiftUI

/// Builds S-02 from its feature protocol only; the sheets come in as closures built by the composition
/// root, so `MySprintViewModel` sees only its protocol (PATTERNS 7, TSD SP 7). No settings builder yet.
@MainActor
struct MySprintBuilder {
    private let interactor: any MySprintInteractor
    private let taskEditor: @MainActor (TaskEditorLaunch) -> AnyView
    private let addTasks: @MainActor () -> AnyView
    private let wrapUp: @MainActor (WrapUpLaunch, @escaping @MainActor () -> Void) -> AnyView

    /// `taskEditor`: S-05 (new with origin `.mySprint`, or edit). `addTasks`: S-04, My Sprint variant.
    /// `wrapUp`: the S-03 container for a launch and the closure that clears the sheet (SC TSD 8.1
    /// `dismissSheet`).
    init(
        interactor: any MySprintInteractor,
        taskEditor: @escaping @MainActor (TaskEditorLaunch) -> AnyView,
        addTasks: @escaping @MainActor () -> AnyView,
        wrapUp: @escaping @MainActor (WrapUpLaunch, @escaping @MainActor () -> Void) -> AnyView
    ) {
        self.interactor = interactor
        self.taskEditor = taskEditor
        self.addTasks = addTasks
        self.wrapUp = wrapUp
    }

    func build() -> MySprintView {
        MySprintView(
            viewModel: MySprintViewModel(interactor: interactor),
            taskEditor: taskEditor,
            addTasks: addTasks,
            wrapUp: wrapUp
        )
    }
}
