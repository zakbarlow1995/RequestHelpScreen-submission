import Foundation
import Observation

/// Demo-only simulation state: selected case, language, installed-app answer and
/// whether the in-app App Store page should fail.
@Observable
@MainActor
final class DemoSettings {
    var simulateInstalled: Bool
    var simulateStoreFailure: Bool
    var selectedDemoID: String

    var languageOverride: String?

    @ObservationIgnored private let launchLanguageOverride: String?
    @ObservationIgnored private let launchStoreFailure: Bool

    init(launchArguments: LaunchArguments, catalog: DemoCatalog) {
        let initial = catalog.demo(withID: launchArguments.demoCaseID ?? "") ?? catalog.defaultCase

        simulateInstalled = initial.appInstalled
        simulateStoreFailure = launchArguments.appStoreFails || initial.storeFails
        selectedDemoID = initial.id
        languageOverride = launchArguments.languageOverride
        launchLanguageOverride = launchArguments.languageOverride
        launchStoreFailure = launchArguments.appStoreFails
    }

    func apply(_ demo: DemoCase) {
        selectedDemoID = demo.id
        simulateInstalled = demo.appInstalled
        simulateStoreFailure = launchStoreFailure || demo.storeFails
        if launchLanguageOverride == nil {
            languageOverride = demo.language
        }
    }

    var preferredLanguages: [String] {
        if let languageOverride, !languageOverride.isEmpty {
            return [languageOverride]
        }
        return Locale.preferredLanguages
    }

    var languageSelection: String {
        get { languageOverride ?? "device" }
        set { languageOverride = newValue == "device" ? nil : newValue }
    }
}
