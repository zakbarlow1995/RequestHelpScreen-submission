import Foundation
import RequestHelpCore
import RequestHelpData

/// Parsed launch arguments used to script the demo and UI tests.
struct LaunchArguments: Equatable, Sendable {
    let demoCaseID: String?
    let languageOverride: String?
    let appStoreFails: Bool

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        demoCaseID = Self.value(after: "-demoCase", in: arguments)
        languageOverride = Self.value(after: "-language", in: arguments)
        appStoreFails = arguments.contains("-appStoreFails")
    }

    private static func value(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag),
              arguments.indices.contains(index + 1) else {
            return nil
        }
        return arguments[index + 1]
    }
}

/// App-wide dependencies, assembled once at launch and injected into the models.
struct AppDependencies: Sendable {
    let service: MockConfigService
    let persistence: UserDefaultsConfigPersistence
    let log: HelpEventLog
    let urlOpener: any URLOpening
    let appLauncher: any AppLaunching
    let launchArguments: LaunchArguments
}
