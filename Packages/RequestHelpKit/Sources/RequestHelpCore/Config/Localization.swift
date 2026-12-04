import Foundation

/// The set of config-supplied labels the Request help UI can render.
public struct HelpStrings: Equatable, Sendable {
    public let title: String
    public let message: String
    public let openApp: String
    public let openPage: String
    public let callSupport: String
    public let installTitle: String
    public let installMessage: String
    public let installButton: String
    public let unavailableTitle: String
    public let unavailableMessage: String
}

extension HelpConfig {
    /// The first device language the config supports, otherwise the default language.
    ///
    /// Matching is per-language: a device set to `es-MX` uses the config's `es`
    /// strings. Region-specific config entries win over base-language entries.
    public func resolvedLanguage(preferredLanguages: [String]) -> String {
        for preferred in preferredLanguages {
            let tag = LanguageTag.canonical(preferred)
            guard !tag.isEmpty else { continue }

            if strings[tag] != nil {
                return tag
            }

            let base = LanguageTag.base(tag)
            if let match = strings.keys.sorted().first(where: { LanguageTag.base($0) == base }) {
                return match
            }
        }
        return defaultLanguage
    }

    /// Resolves every label using the device language, falling back per key to
    /// the default language. Validation guarantees the fallback has a value.
    public func localizedStrings(preferredLanguages: [String]) -> HelpStrings {
        let language = resolvedLanguage(preferredLanguages: preferredLanguages)
        let defaultStrings = strings[defaultLanguage] ?? [:]
        let localized = strings[language] ?? [:]

        func value(_ key: String) -> String {
            guard let value = localized[key] ?? defaultStrings[key] else {
                preconditionFailure("HelpConfig validation guarantees a value for '\(key)'.")
            }
            return value
        }

        return HelpStrings(
            title: value("title"),
            message: value("message"),
            openApp: value("openApp"),
            openPage: value("openPage"),
            callSupport: value("callSupport"),
            installTitle: value("installTitle"),
            installMessage: value("installMessage"),
            installButton: value("installButton"),
            unavailableTitle: value("unavailableTitle"),
            unavailableMessage: value("unavailableMessage")
        )
    }
}
