import SwiftUI

/// Builds S-02 from its feature protocol only (PATTERNS 7, TSD SP 7).
/// Iteration 0: no sheets yet, so no sheet builders are taken.
@MainActor
struct MySprintBuilder {
    private let interactor: any MySprintInteractor

    init(interactor: any MySprintInteractor) {
        self.interactor = interactor
    }

    func build() -> MySprintView {
        MySprintView(viewModel: MySprintViewModel(interactor: interactor))
    }
}
