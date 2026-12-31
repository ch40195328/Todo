import SwiftUI

/// Builds S-05 from its feature protocol (PATTERNS 7).
@MainActor
struct TaskEditorBuilder {
    private let interactor: any TaskEditorInteractor

    init(interactor: any TaskEditorInteractor) {
        self.interactor = interactor
    }

    func build(launch: TaskEditorLaunch) -> TaskEditorView {
        TaskEditorView(viewModel: TaskEditorViewModel(interactor: interactor, mode: launch.mode))
    }
}
