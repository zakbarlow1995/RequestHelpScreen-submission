import Foundation

public enum AppStoreLinks {
    public static let home = URL(string: "https://apps.apple.com/")!

    public static func product(appStoreID: String) -> URL? {
        guard !appStoreID.isEmpty, appStoreID.allSatisfy(\.isNumber) else { return nil }
        return URL(string: "https://apps.apple.com/app/id\(appStoreID)")
    }

    /// The product page when the config supplied a valid ID, otherwise the store home.
    public static func url(appStoreID: String?) -> URL {
        appStoreID.flatMap(product) ?? home
    }
}

/// Decides where an install tap ends up. The app owns the in-app store page, but
/// the fallback rule is domain logic so it can be tested with a fake opener.
public struct InstallCoordinator: Sendable {
    private let urlOpener: URLOpening

    public init(urlOpener: URLOpening) {
        self.urlOpener = urlOpener
    }

    /// Used when the in-app App Store page fails to load: the user still gets
    /// to the product page (or the store home when there is no valid ID).
    @discardableResult
    public func openStoreAfterInAppFailure(appStoreID: String?) async -> Bool {
        await urlOpener.open(AppStoreLinks.url(appStoreID: appStoreID))
    }

    /// Used for the no-ID install path, which goes straight to the store home.
    @discardableResult
    public func openStore(appStoreID: String?) async -> Bool {
        await urlOpener.open(AppStoreLinks.url(appStoreID: appStoreID))
    }
}
