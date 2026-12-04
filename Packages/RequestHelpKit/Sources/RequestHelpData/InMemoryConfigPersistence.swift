import Foundation
import RequestHelpCore

/// In-memory persistence used by tests and SwiftUI previews.
public final class InMemoryConfigPersistence: ConfigPersistence, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: Data?

    public init(initialData: Data? = nil) {
        self.storage = initialData
    }

    public func load() -> Data? {
        lock.lock()
        defer { lock.unlock() }
        return storage
    }

    public func save(_ data: Data) throws {
        lock.lock()
        defer { lock.unlock() }
        storage = data
    }
}
