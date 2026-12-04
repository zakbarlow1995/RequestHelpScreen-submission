// Imported so Xcode's App Intents metadata step finds a framework dependency.
// The app defines no intents; this keeps the build log free of the metadata
// tool's "no AppIntents.framework dependency found" warning.
import AppIntents
import SwiftUI

@main
struct RequestHelpScreenApp: App {
    @State private var launchState = AppBootstrap.launch()

    var body: some Scene {
        WindowGroup {
            switch launchState {
            case .ready(let appModel):
                RootView()
                    .environment(appModel)
            case .failed(let failure):
                StartupErrorView(failure: failure)
            }
        }
    }
}
