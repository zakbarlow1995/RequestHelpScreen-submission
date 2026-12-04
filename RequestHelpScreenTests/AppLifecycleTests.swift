import Foundation
import SwiftUI
import Testing
@testable import RequestHelpScreen

@Suite("Launch lifecycle")
struct AppLifecycleTests {
    @Test("Launch arguments parse flags and values")
    func launchArgumentsParse() {
        let arguments = LaunchArguments(arguments: [
            "RequestHelpScreen",
            "-demoCase", "help-page",
            "-language", "es",
            "-appStoreFails",
        ])

        #expect(arguments.demoCaseID == "help-page")
        #expect(arguments.languageOverride == "es")
        #expect(arguments.appStoreFails)
    }

    @Test("The first activation is covered by launch, later ones refresh")
    @MainActor
    func foregroundRefreshPolicy() {
        let lifecycle = AppLifecycle()

        #expect(lifecycle.beginLaunchArgumentsOnce())
        #expect(lifecycle.beginLaunchArgumentsOnce() == false)

        #expect(lifecycle.shouldRefresh(for: .active) == false)
        #expect(lifecycle.shouldRefresh(for: .background) == false)
        #expect(lifecycle.shouldRefresh(for: .active))
        #expect(lifecycle.shouldRefresh(for: .active) == false)
    }
}
