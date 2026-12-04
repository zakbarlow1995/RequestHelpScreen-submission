import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            DemoView()
        }
        .task {
            await app.applyLaunchArgumentsIfNeeded()
        }
        .onChange(of: scenePhase) { _, phase in
            app.handleScenePhase(phase)
        }
    }
}
