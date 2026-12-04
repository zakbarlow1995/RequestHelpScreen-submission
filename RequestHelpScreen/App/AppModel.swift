import Foundation
import Observation
import SwiftUI
import RequestHelpCore
import RequestHelpData

/// A typed navigation route. The help route carries the exact config snapshot
/// that should be shown, making the "new config on next open" rule explicit.
enum AppRoute: Hashable {
    case help(HelpScreenSnapshot)
}

struct HelpScreenSnapshot: Hashable {
    let config: HelpConfig
    let preferredLanguages: [String]
    let simulateInstalled: Bool
    let simulateStoreFailure: Bool
}

@Observable
@MainActor
final class AppModel {
    let dependencies: AppDependencies
    let store: ConfigStore
    let settings: DemoSettings
    let catalog: DemoCatalog

    @ObservationIgnored private let lifecycle: AppLifecycle

    init(
        bundledData: Data,
        dependencies: AppDependencies,
        lifecycle: AppLifecycle? = nil
    ) throws {
        self.dependencies = dependencies
        self.store = try ConfigStore(
            bundledData: bundledData,
            service: dependencies.service,
            persistence: dependencies.persistence,
            log: dependencies.log
        )

        let catalog = DemoCatalog(cases: DemoConfigs.makeCases(bundledData: bundledData))
        self.catalog = catalog
        self.settings = DemoSettings(
            launchArguments: dependencies.launchArguments,
            catalog: catalog
        )
        self.lifecycle = lifecycle ?? AppLifecycle()
    }

    /// Called once from the root view. Keeps launch-argument handling out of
    /// `init`, after every stored property has been initialised.
    ///
    /// A normal launch keeps the bundled or last saved config and refreshes in
    /// the background. Only an explicit `-demoCase` delivers a scripted config.
    func applyLaunchArgumentsIfNeeded() async {
        guard lifecycle.beginLaunchArgumentsOnce() else { return }

        guard let demoCaseID = dependencies.launchArguments.demoCaseID,
              let demo = catalog.demo(withID: demoCaseID) else {
            store.startRefresh()
            return
        }

        await select(demo)
    }

    func select(_ demo: DemoCase) async {
        settings.apply(demo)

        await store.resetBaseline()
        await dependencies.service.replaceQueue(with: demo.responses)

        if demo.autoRefresh {
            await store.refreshNow()
        } else {
            store.refreshEvents()
        }
    }

    var preferredLanguages: [String] {
        settings.preferredLanguages
    }

    func handleScenePhase(_ phase: ScenePhase) {
        if lifecycle.shouldRefresh(for: phase) {
            store.startRefresh()
        }
    }

    var helpSnapshot: HelpScreenSnapshot {
        HelpScreenSnapshot(
            config: store.latest,
            preferredLanguages: settings.preferredLanguages,
            simulateInstalled: settings.simulateInstalled,
            simulateStoreFailure: settings.simulateStoreFailure
        )
    }

    func makeHelpScreenModel(for snapshot: HelpScreenSnapshot) -> HelpScreenModel {
        HelpScreenModel(
            config: snapshot.config,
            preferredLanguages: snapshot.preferredLanguages,
            simulateInstalled: snapshot.simulateInstalled,
            simulateStoreFailure: snapshot.simulateStoreFailure,
            urlOpener: dependencies.urlOpener,
            appLauncher: dependencies.appLauncher,
            log: dependencies.log
        )
    }
}
