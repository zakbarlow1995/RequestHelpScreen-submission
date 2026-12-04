import Foundation

/// A partner app entry from the remote config.
public struct PartnerApp: Equatable, Hashable, Sendable {
    public let bundleID: String
    public let appStoreID: String?
    public let urlScheme: String?
    public let isHelpApp: Bool

    public init(bundleID: String, appStoreID: String?, urlScheme: String?, isHelpApp: Bool) {
        self.bundleID = bundleID
        self.appStoreID = appStoreID
        self.urlScheme = urlScheme
        self.isHelpApp = isHelpApp
    }

    /// The URL used to launch the partner app, when the config supplies a valid scheme.
    public var launchURL: URL? {
        guard let urlScheme, let url = URL(string: urlScheme), url.scheme != nil else {
            return nil
        }
        return url
    }

    public var hasValidBundleID: Bool {
        let trimmed = bundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.lowercased() != "null"
    }
}

/// A validated, tenant-supplied Request help configuration.
///
/// Instances of this type are always valid: blank/"null" values have been
/// discarded, non-HTTPS URLs removed, and the default language is guaranteed to
/// contain every string the screen needs.
///
/// `HelpConfigDecoder.decode(_:)` is the only public construction path. The
/// memberwise initialiser is internal so callers cannot create a config that
/// bypasses validation.
public struct HelpConfig: Equatable, Hashable, Sendable {
    /// Every key the UI can render. The default language must provide all of them.
    public static let requiredStringKeys = [
        "title",
        "message",
        "openApp",
        "openPage",
        "callSupport",
        "installTitle",
        "installMessage",
        "installButton",
        "unavailableTitle",
        "unavailableMessage",
    ]

    public let version: Int
    /// Canonical (lowercase, dash-separated) language tag.
    public let defaultLanguage: String
    public let helpURL: URL?
    public let supportPhone: String?
    public let apps: [PartnerApp]
    /// Strings keyed by canonical language tag.
    public let strings: [String: [String: String]]
    public let isRequestHelpEnabled: Bool

    init(
        version: Int,
        defaultLanguage: String,
        helpURL: URL?,
        supportPhone: String?,
        apps: [PartnerApp],
        strings: [String: [String: String]],
        isRequestHelpEnabled: Bool
    ) {
        self.version = version
        self.defaultLanguage = defaultLanguage
        self.helpURL = helpURL
        self.supportPhone = supportPhone
        self.apps = apps
        self.strings = strings
        self.isRequestHelpEnabled = isRequestHelpEnabled
    }
}

// MARK: - Language tags

enum LanguageTag {
    static func canonical(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "_", with: "-")
            .lowercased()
    }

    static func base(_ tag: String) -> String {
        guard let first = tag.split(separator: "-").first else { return tag }
        return String(first)
    }
}
