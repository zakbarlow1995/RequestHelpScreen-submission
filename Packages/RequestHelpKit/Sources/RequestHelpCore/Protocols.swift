import Foundation

/// Fetches raw config JSON. The real implementation would hit the network; the
/// demo app uses `MockConfigService`.
public protocol ConfigService: Sendable {
    func fetchConfigData() async throws -> Data
}

/// Stores the last good config on disk.
public protocol ConfigPersistence: Sendable {
    func load() -> Data?
    func save(_ data: Data) throws
}

public protocol URLOpening: Sendable {
    @discardableResult
    func open(_ url: URL) async -> Bool
}
