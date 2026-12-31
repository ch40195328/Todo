import SwiftUI

/// Builds the app-level overlay from its feature protocol (PATTERNS 7, TSD BT 7).
@MainActor
struct TransientBarsBuilder {
    private let interactor: any TransientBarsInteractor

    init(interactor: any TransientBarsInteractor) {
        self.interactor = interactor
    }

    func build() -> TransientBarsView {
        TransientBarsView(viewModel: TransientBarsViewModel(interactor: interactor))
    }
}
