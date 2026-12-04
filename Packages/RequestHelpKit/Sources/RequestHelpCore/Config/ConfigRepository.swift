import Foundation

public enum RefreshOutcome: Equatable, Sendable {
    case applied(version: Int)
    case ignoredAsOlder(version: Int)
    case rejected(RefreshRejection)
}

public struct ConfigBootstrap: Equatable, Sendable {
    public let config: HelpConfig
    public let data: Data

    public init(config: HelpConfig, data: Data) {
        self.config = config
        self.data = data
    }
}

public enum BootstrapError: Error, Equatable, Sendable {
    case invalidBundledConfig
}

public enum ConfigBootstrapper {
    /// Shows the last saved config when it still validates, otherwise the
    /// bundled config. Never boots from a corrupt saved payload.
    public static func load(
        bundledData: Data,
        persistence: ConfigPersistence
    ) throws -> ConfigBootstrap {
        let bundledConfig: HelpConfig
        do {
            bundledConfig = try HelpConfigDecoder.decode(bundledData)
        } catch {
            throw BootstrapError.invalidBundledConfig
        }

        if let saved = persistence.load(),
           let savedConfig = try? HelpConfigDecoder.decode(saved) {
            return ConfigBootstrap(config: savedConfig, data: saved)
        }
        return ConfigBootstrap(config: bundledConfig, data: bundledData)
    }
}

/// Serialises the version check, persistence write and in-memory swap.
///
/// Refreshes are free to overlap and finish in any order: each `refresh()`
/// awaits its own fetch, then re-enters this actor and re-checks the version
/// against the latest committed config before doing anything. Because Swift
/// actors are reentrant, awaiting the service does not block other refreshes,
/// but the compare-and-commit block contains no suspension point.
public actor ConfigRepository {
    public private(set) var currentConfig: HelpConfig

    private let service: ConfigService
    private let persistence: ConfigPersistence
    private let log: HelpEventLogging

    public init(
        config: HelpConfig,
        service: ConfigService,
        persistence: ConfigPersistence,
        log: HelpEventLogging
    ) {
        self.currentConfig = config
        self.service = service
        self.persistence = persistence
        self.log = log
    }

    @discardableResult
    public func refresh() async -> RefreshOutcome {
        let data: Data
        do {
            data = try await service.fetchConfigData()
        } catch is CancellationError {
            log.record(.refreshRejected(reason: .cancelled))
            return .rejected(.cancelled)
        } catch {
            log.record(.refreshRejected(reason: .serviceUnavailable))
            return .rejected(.serviceUnavailable)
        }

        let candidate: HelpConfig
        do {
            candidate = try HelpConfigDecoder.decode(data)
        } catch {
            log.record(.refreshRejected(reason: .invalidConfig))
            return .rejected(.invalidConfig)
        }

        // From here to the end of the method there is no `await`, so the
        // version check and the commit cannot be interleaved by another refresh.
        guard candidate.version > currentConfig.version else {
            log.record(.refreshIgnoredAsOlder(version: candidate.version))
            return .ignoredAsOlder(version: candidate.version)
        }

        do {
            try persistence.save(data)
        } catch {
            log.record(.refreshRejected(reason: .saveFailed))
            return .rejected(.saveFailed)
        }

        currentConfig = candidate
        log.record(.refreshApplied(version: candidate.version))
        return .applied(version: candidate.version)
    }

    /// Demo/debug only: resets the last-good baseline so every scripted demo case
    /// starts from the same version. Production code never calls this.
    public func replaceBaseline(with data: Data) throws {
        let config = try HelpConfigDecoder.decode(data)
        try persistence.save(data)
        currentConfig = config
    }
}
