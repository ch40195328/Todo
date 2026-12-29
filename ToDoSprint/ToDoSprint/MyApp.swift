import SwiftUI

/// App entry. Builds the one object graph through `AppComposer` and hands it to `RootBuilder`
/// as each feature protocol (PATTERNS 7). With the `-ui-testing` launch argument the store is
/// in memory, so UI tests always start at onboarding.
@main struct MyApp: App {
    private let rootBuilder: RootBuilder

    init() {
        let inMemory = ProcessInfo.processInfo.arguments.contains("-ui-testing")
        let core = AppComposer.makeCoreInteractor(inMemory: inMemory)
        rootBuilder = RootBuilder(interactor: core, onboardingInteractor: core, mySprintInteractor: core)
    }

    var body: some Scene {
        WindowGroup {
            rootBuilder.build()
        }
    }
}
