import Foundation
import RequestHelpCore
import RequestHelpData

enum AppLaunchState {
    case ready(AppModel)
    case failed(AppStartupFailure)
}

struct AppStartupFailure: Error, Equatable, Sendable {
    let title: String
    let message: String
}

private enum AppStartupError: Error {
    case missingBundledConfig
    case unreadableBundledConfig

    var message: String {
        switch self {
        case .missingBundledConfig:
            "BundledConfig.json is missing from the app bundle."
        case .unreadableBundledConfig:
            "BundledConfig.json could not be read."
        }
    }
}

/// Loads the bundled config and assembles the app dependencies. A bad bundle is
/// surfaced as a startup error screen instead of crashing the app.
@MainActor
enum AppBootstrap {
    static func launch(
        bundle: Bundle = .main,
        arguments: [String] = ProcessInfo.processInfo.arguments
    ) -> AppLaunchState {
        do {
            let data = try bundledConfigData(in: bundle)
            let launchArguments = LaunchArguments(arguments: arguments)
            let dependencies = AppDependencies(
                service: MockConfigService(responses: [
                    .data(data, delay: .milliseconds(500)),
                ]),
                persistence: UserDefaultsConfigPersistence(),
                log: HelpEventLog(),
                urlOpener: SystemURLOpener(),
                appLauncher: SystemAppLauncher(),
                launchArguments: launchArguments
            )

            return .ready(try AppModel(bundledData: data, dependencies: dependencies))
        } catch let error as AppStartupError {
            return .failed(AppStartupFailure(
                title: "Unable to load configuration",
                message: error.message
            ))
        } catch {
            return .failed(AppStartupFailure(
                title: "Unable to load configuration",
                message: "BundledConfig.json is invalid: \(error)"
            ))
        }
    }

    private static func bundledConfigData(in bundle: Bundle) throws -> Data {
        // Xcode may copy resources flat or preserve the synchronized folder path.
        let url = bundle.url(forResource: "BundledConfig", withExtension: "json")
            ?? bundle.url(
                forResource: "BundledConfig",
                withExtension: "json",
                subdirectory: "Resources"
            )

        guard let url else {
            throw AppStartupError.missingBundledConfig
        }
        do {
            return try Data(contentsOf: url)
        } catch {
            throw AppStartupError.unreadableBundledConfig
        }
    }
}
