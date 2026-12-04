import Foundation

public enum HelpConfigError: Error, Equatable, Sendable {
    case malformedJSON
    case missingDefaultLanguage
    case missingStringsForDefaultLanguage
    case missingRequiredString(key: String)
}

/// Decodes and validates tenant config JSON.
///
/// Decoding is deliberately lenient about fields the screen doesn't understand,
/// and strict about the things that would let the screen render a broken or
/// unhelpful state: the default language must exist and must contain every
/// label the UI can show.
public enum HelpConfigDecoder {
    public static func decode(_ data: Data) throws -> HelpConfig {
        guard let object = try? JSONSerialization.jsonObject(with: data),
              let root = object as? [String: Any] else {
            throw HelpConfigError.malformedJSON
        }

        guard let rawDefaultLanguage = stringValue(root["defaultLanguage"]) else {
            throw HelpConfigError.missingDefaultLanguage
        }
        let defaultLanguage = LanguageTag.canonical(rawDefaultLanguage)

        let strings = parseStrings(root["strings"])
        guard let defaultStrings = strings[defaultLanguage] else {
            throw HelpConfigError.missingStringsForDefaultLanguage
        }

        for key in HelpConfig.requiredStringKeys where defaultStrings[key] == nil {
            throw HelpConfigError.missingRequiredString(key: key)
        }

        let apps = (root["apps"] as? [Any] ?? []).compactMap(parseApp)

        return HelpConfig(
            version: max(0, intValue(root["version"]) ?? 0),
            defaultLanguage: defaultLanguage,
            helpURL: parseHTTPSURL(root["helpUrl"]),
            supportPhone: stringValue(root["supportPhone"]),
            apps: apps,
            strings: strings,
            isRequestHelpEnabled: parseRequestHelpFeature(root["features"])
        )
    }

    // MARK: - Fields

    private static func parseStrings(_ value: Any?) -> [String: [String: String]] {
        guard let raw = value as? [String: Any] else { return [:] }

        var result: [String: [String: String]] = [:]
        for (language, entry) in raw {
            let tag = LanguageTag.canonical(language)
            guard !tag.isEmpty, let entry = entry as? [String: Any] else { continue }

            var values: [String: String] = [:]
            for (key, text) in entry {
                guard let text = stringValue(text) else { continue }
                values[key.trimmingCharacters(in: .whitespacesAndNewlines)] = text
            }
            if !values.isEmpty {
                result[tag] = values
            }
        }
        return result
    }

    private static func parseApp(_ value: Any) -> PartnerApp? {
        guard let dictionary = value as? [String: Any],
              let bundleID = stringValue(dictionary["bundleId"]) else {
            return nil
        }

        return PartnerApp(
            bundleID: bundleID,
            appStoreID: parseAppStoreID(dictionary["appStoreId"]),
            urlScheme: parseURLScheme(dictionary["urlScheme"]),
            isHelpApp: boolValue(dictionary["isHelpApp"]) ?? false
        )
    }

    private static func parseAppStoreID(_ value: Any?) -> String? {
        guard let raw = stringValue(value) else { return nil }

        var digits = raw
        if digits.lowercased().hasPrefix("id") {
            digits = String(digits.dropFirst(2))
        }
        guard !digits.isEmpty, digits.allSatisfy(\.isASCIIDigit) else { return nil }
        return digits
    }

    private static func parseURLScheme(_ value: Any?) -> String? {
        guard let raw = stringValue(value),
              raw.contains("://"),
              let url = URL(string: raw),
              let scheme = url.scheme,
              !scheme.isEmpty else {
            return nil
        }
        return raw
    }

    private static func parseHTTPSURL(_ value: Any?) -> URL? {
        guard let raw = stringValue(value),
              let url = URL(string: raw),
              url.scheme?.lowercased() == "https",
              url.host?.isEmpty == false else {
            return nil
        }
        return url
    }

    private static func parseRequestHelpFeature(_ value: Any?) -> Bool {
        guard let features = value as? [String: Any],
              let enabled = boolValue(features["requestHelp"]) else {
            return true
        }
        return enabled
    }

    // MARK: - Primitive helpers

    /// Trims text and treats blank values and the literal string "null" as missing.
    private static func stringValue(_ value: Any?) -> String? {
        guard let string = value as? String else { return nil }
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.lowercased() != "null" else { return nil }
        return trimmed
    }

    private static func boolValue(_ value: Any?) -> Bool? {
        value as? Bool
    }

    private static func intValue(_ value: Any?) -> Int? {
        if let number = value as? NSNumber, CFGetTypeID(number) != CFBooleanGetTypeID() {
            return number.intValue
        }
        if let string = value as? String, let integer = Int(string) {
            return integer
        }
        return nil
    }
}

private extension Character {
    var isASCIIDigit: Bool {
        unicodeScalars.count == 1 && unicodeScalars.allSatisfy { (48...57).contains($0.value) }
    }
}
