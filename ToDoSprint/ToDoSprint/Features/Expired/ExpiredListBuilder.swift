import SwiftUI

/// Builds S-10 from its feature protocol; S-11 and S-12 come in as closures built by the composition
/// root (PATTERNS 7; TSD EX 7.1). The closures run inside `body` and must not do real work.
@MainActor
struct ExpiredListBuilder {
    private let interactor: any ExpiredListInteractor
    private let extendBuilder: @MainActor (TaskID, ExtendHost) -> AnyView
    private let detailsBuilder: @MainActor (TaskID) -> AnyView

    /// `extendBuilder`: S-11 as a sheet. `detailsBuilder`: S-12, the task editor in mode `.expired(id)`.
    init(
        interactor: any ExpiredListInteractor,
        extendBuilder: @escaping @MainActor (TaskID, ExtendHost) -> AnyView,
        detailsBuilder: @escaping @MainActor (TaskID) -> AnyView
    ) {
        self.interactor = interactor
        self.extendBuilder = extendBuilder
        self.detailsBuilder = detailsBuilder
    }

    func build() -> ExpiredListView {
        ExpiredListView(
            viewModel: ExpiredListViewModel(interactor: interactor),
            extendBuilder: extendBuilder,
            detailsBuilder: detailsBuilder
        )
    }
}
