import SwiftUI

/// Builds S-11 from its feature protocol (PATTERNS 7; TSD EX 7.1). The task and host come per launch,
/// as `TaskEditorBuilder` takes its launch, so one builder serves S-10 and S-12.
@MainActor
struct ExtendBuilder {
    private let interactor: any ExtendInteractor

    init(interactor: any ExtendInteractor) {
        self.interactor = interactor
    }

    func build(taskID: TaskID, host: ExtendHost) -> ExtendView {
        ExtendView(viewModel: ExtendViewModel(interactor: interactor, taskID: taskID, host: host))
    }
}
