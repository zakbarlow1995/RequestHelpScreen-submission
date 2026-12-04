import Foundation
import Testing
import RequestHelpCore
import RequestHelpData
@testable import RequestHelpScreen

enum DemoTestFixtures {
    static var bundledData: Data {
        get throws {
            let url = try #require(
                Bundle.main.url(forResource: "BundledConfig", withExtension: "json"),
                "BundledConfig.json is missing from the app bundle."
            )
            return try Data(contentsOf: url)
        }
    }

    static func config(for demoCaseID: String) throws -> HelpConfig {
        let cases = DemoConfigs.makeCases(bundledData: try bundledData)
        let demo = try #require(cases.first { $0.id == demoCaseID })
        let response = try #require(demo.responses.first)
        guard case .data(let data) = response.payload else {
            throw DemoConfigTestError.notData
        }
        return try HelpConfigDecoder.decode(data)
    }
}

enum DemoConfigTestError: Error {
    case notData
}

struct FailingAppLauncher: AppLaunching {
    func launch(_ url: URL) async -> Bool {
        false
    }
}

actor RecordingURLOpener: URLOpening {
    private var storage: [URL] = []

    /// Mirrors the simulator: only web URLs open; a custom scheme fails, which
    /// is how the screen detects a missing partner app.
    func open(_ url: URL) -> Bool {
        guard url.scheme == "https" || url.scheme == "http" else { return false }
        storage.append(url)
        return true
    }

    var urls: [URL] {
        storage
    }
}

actor AttemptRecordingURLOpener: URLOpening {
    private var storage: [URL] = []

    func open(_ url: URL) -> Bool {
        storage.append(url)
        return true
    }

    var urls: [URL] {
        storage
    }
}
