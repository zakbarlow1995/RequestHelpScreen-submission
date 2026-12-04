import Foundation
import Testing
import RequestHelpCore
import RequestHelpData
@testable import RequestHelpScreen

@Suite("App launch behaviour")
struct AppModelTests {
    @Test("A normal launch refreshes without resetting the saved baseline")
    @MainActor
    func normalLaunchRefreshes() async throws {
        let bundled = try DemoTestFixtures.bundledData
        let saved = try configData(bundled, version: 9)
        let fetched = try configData(bundled, version: 8)

        let suiteName = "AppModelTests.normalLaunch"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let persistence = UserDefaultsConfigPersistence(defaults: defaults, key: "config")
        try persistence.save(saved)

        let model = try AppModel(
            bundledData: bundled,
            dependencies: AppDependencies(
                service: MockConfigService(responses: [.data(fetched)]),
                persistence: persistence,
                log: HelpEventLog(),
                urlOpener: RecordingURLOpener(),
                appLauncher: FailingAppLauncher(),
                launchArguments: LaunchArguments(arguments: ["RequestHelpScreen"])
            )
        )

        // The last saved config is shown at launch.
        #expect(model.store.latest.version == 9)

        await model.applyLaunchArgumentsIfNeeded()
        try await waitUntil { model.store.lastOutcome != nil }

        // A normal launch refreshes but keeps the newer saved baseline, so the
        // fetched older config is ignored rather than applied.
        #expect(model.store.lastOutcome == .ignoredAsOlder(version: 8))
        #expect(model.store.latest.version == 9)
    }

    private func configData(_ data: Data, version: Int) throws -> Data {
        var root = try #require(
            JSONSerialization.jsonObject(with: data) as? [String: Any]
        )
        root["version"] = version
        return try JSONSerialization.data(withJSONObject: root)
    }

    @MainActor
    private func waitUntil(
        timeout: Duration = .seconds(2),
        _ condition: () -> Bool
    ) async throws {
        let deadline = ContinuousClock.now.advanced(by: timeout)
        while !condition() {
            if ContinuousClock.now > deadline {
                throw WaitError.timedOut
            }
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    private enum WaitError: Error {
        case timedOut
    }
}
