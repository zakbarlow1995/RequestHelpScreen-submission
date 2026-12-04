import Foundation
import Observation
import RequestHelpCore

/// Owns the last-good config shown by the app and drives background refreshes.
@Observable
@MainActor
final class ConfigStore {
    private(set) var latest: HelpConfig
    private(set) var events: [LoggedEvent] = []
    private(set) var lastOutcome: RefreshOutcome?
    private(set) var isRefreshing = false

    private let bundledData: Data
    private let log: HelpEventLog
    private var repository: ConfigRepository
    private var activeRefreshes = 0

    init(
        bundledData: Data,
        service: ConfigService,
        persistence: ConfigPersistence,
        log: HelpEventLog
    ) throws {
        let bootstrap = try ConfigBootstrapper.load(
            bundledData: bundledData,
            persistence: persistence
        )

        self.bundledData = bundledData
        self.latest = bootstrap.config
        self.log = log
        self.events = log.events()
        self.repository = ConfigRepository(
            config: bootstrap.config,
            service: service,
            persistence: persistence,
            log: log
        )
    }

    /// Starts a refresh without blocking the caller; launches, foregrounding and
    /// pull to refresh can all overlap.
    func startRefresh() {
        Task { await refreshNow() }
    }

    func refreshNow() async {
        activeRefreshes += 1
        isRefreshing = true

        let outcome = await repository.refresh()
        lastOutcome = outcome
        latest = await repository.currentConfig
        events = log.events()

        activeRefreshes -= 1
        isRefreshing = activeRefreshes > 0
    }

    /// Demo/debug only: every scripted case starts from the bundled baseline.
    func resetBaseline() async {
        do {
            try await repository.replaceBaseline(with: bundledData)
            latest = await repository.currentConfig
        } catch {
            // The bundled config is validated by the app at launch.
        }
        events = log.events()
    }

    func refreshEvents() {
        events = log.events()
    }
}

extension RefreshOutcome {
    var summary: String {
        switch self {
        case .applied(let version):
            "Applied v\(version)"
        case .ignoredAsOlder(let version):
            "Ignored v\(version) as older"
        case .rejected(let reason):
            "Rejected (\(reason.rawValue))"
        }
    }
}
