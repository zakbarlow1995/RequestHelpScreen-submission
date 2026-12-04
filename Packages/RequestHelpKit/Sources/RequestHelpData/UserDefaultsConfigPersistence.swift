import Foundation
import RequestHelpCore

/// Persists the last good config JSON in `UserDefaults`.
public final class UserDefaultsConfigPersistence: ConfigPersistence, @unchecked Sendable {
    private let defaults: UserDefaults
    private let key: String

    public init(
        defaults: UserDefaults = .standard,
        key: String = "requestHelp.lastGoodConfig"
    ) {
        self.defaults = defaults
        self.key = key
    }

    public func load() -> Data? {
        defaults.data(forKey: key)
    }

    public func save(_ data: Data) throws {
        defaults.set(data, forKey: key)
    }
}
