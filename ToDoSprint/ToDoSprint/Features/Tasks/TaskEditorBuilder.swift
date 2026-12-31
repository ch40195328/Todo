import SwiftUI

/// Builds S-05 and its expired variant S-12 from its feature protocol (PATTERNS 7). S-11, pushed inside
/// S-12, comes in as a closure built by the composition root (BT TSD 7; EX TSD 7.1).
@MainActor
struct TaskEditorBuilder {
    private let interactor: any TaskEditorInteractor
    private let extendBuilder: @MainActor (TaskID, ExtendHost) -> AnyView

    init(
        interactor: any TaskEditorInteractor,
        extendBuilder: @escaping @MainActor (TaskID, ExtendHost) -> AnyView
    ) {
        self.interactor = interactor
        self.extendBuilder = extendBuilder
    }

    func build(launch: TaskEditorLaunch) -> TaskEditorView {
        TaskEditorView(
            viewModel: TaskEditorViewModel(interactor: interactor, mode: launch.mode),
            extendBuilder: extendBuilder
        )
    }
}
