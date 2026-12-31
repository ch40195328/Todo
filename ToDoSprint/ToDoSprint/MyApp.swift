import SwiftUI

/// App entry. Builds the one object graph and the root builder through `AppComposer` (PATTERNS 7).
/// With the `-ui-testing` launch argument the store is in memory, so UI tests always start at onboarding.
/// Adding `-ui-testing-today yyyy-MM-dd` freezes the clock at noon of that day (`LaunchOptions`).
@main struct MyApp: App {
    private let rootBuilder: RootBuilder

    init() {
        let options = LaunchOptions(arguments: ProcessInfo.processInfo.arguments)
        let core = AppComposer.makeCoreInteractor(inMemory: options.inMemory, clock: options.makeClock())
        rootBuilder = AppComposer.makeRootBuilder(core: core)
    }

    var body: some Scene {
        WindowGroup {
            rootBuilder.build()
        }
    }
}
