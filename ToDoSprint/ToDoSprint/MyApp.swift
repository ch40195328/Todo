import SwiftUI

/// App entry. Builds the one object graph through `AppComposer` and hands each feature its own protocol.
/// With the `-ui-testing` launch argument the store is in memory, so UI tests always start at onboarding.
@main struct MyApp: App {
    @State private var rootViewModel: RootViewModel
    @State private var onboardingViewModel: OnboardingViewModel
    @State private var mySprintViewModel: MySprintViewModel

    init() {
        let inMemory = ProcessInfo.processInfo.arguments.contains("-ui-testing")
        let core = AppComposer.makeCoreInteractor(inMemory: inMemory)
        _rootViewModel = State(initialValue: RootViewModel(interactor: core))
        _onboardingViewModel = State(initialValue: OnboardingViewModel(interactor: core))
        _mySprintViewModel = State(initialValue: MySprintViewModel(interactor: core))
    }

    var body: some Scene {
        WindowGroup {
            RootView(
                viewModel: rootViewModel,
                onboarding: OnboardingView(viewModel: onboardingViewModel),
                mySprint: MySprintView(viewModel: mySprintViewModel)
            )
        }
    }
}
