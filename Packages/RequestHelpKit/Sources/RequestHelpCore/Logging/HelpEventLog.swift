import Foundation

/// Why a refresh did not replace the current config.
public enum RefreshRejection: String, Equatable, Sendable {
    case invalidConfig
    case serviceUnavailable
    case saveFailed
    case cancelled
}

/// An event the app keeps for debugging. Cases deliberately carry no URL,
/// phone number, bundle identifier or other tenant data.
public enum HelpEvent: Equatable, Sendable {
    case refreshApplied(version: Int)
    case refreshIgnoredAsOlder(version: Int)
    case refreshRejected(reason: RefreshRejection)
    case tapIgnored

    public var summary: String {
        switch self {
        case .refreshApplied(let version):
            "Refresh applied · v\(version)"
        case .refreshIgnoredAsOlder(let version):
            "Refresh ignored as older · v\(version)"
        case .refreshRejected(let reason):
            "Refresh rejected · \(reason.rawValue)"
        case .tapIgnored:
            "Tap ignored · action already in progress"
        }
    }
}

public struct LoggedEvent: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let event: HelpEvent
    public let timestamp: Date

    public init(id: UUID = UUID(), event: HelpEvent, timestamp: Date = Date()) {
        self.id = id
        self.event = event
        self.timestamp = timestamp
    }
}

public protocol HelpEventLogging: Sendable {
    func record(_ event: HelpEvent)
}

/// A small, thread-safe, bounded in-memory event log.
public final class HelpEventLog: HelpEventLogging, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [LoggedEvent] = []
    private let limit: Int

    public init(limit: Int = 200) {
        self.limit = limit
    }

    public func record(_ event: HelpEvent) {
        lock.lock()
        defer { lock.unlock() }
        storage.append(LoggedEvent(event: event))
        if storage.count > limit {
            storage.removeFirst(storage.count - limit)
        }
    }

    public func events() -> [LoggedEvent] {
        lock.lock()
        defer { lock.unlock() }
        return storage
    }
}
