import Foundation

/// Small builder helpers for turning the bundled config into scripted variants.
enum DemoJSONBuilder {
    static func root(from data: Data) -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }

    static func variant(
        _ base: [String: Any],
        apps: [[String: Any]],
        version: Int = 8,
        helpURL: String? = "https://example.com/help",
        supportPhone: String? = "+1-555-0100",
        requestHelp: Bool = true,
        mutate: (inout [String: Any]) -> Void = { _ in }
    ) -> Data {
        var root = base
        root["version"] = version
        root["apps"] = apps
        root["features"] = ["requestHelp": requestHelp]

        if let helpURL {
            root["helpUrl"] = helpURL
        } else {
            root.removeValue(forKey: "helpUrl")
        }

        if let supportPhone {
            root["supportPhone"] = supportPhone
        } else {
            root.removeValue(forKey: "supportPhone")
        }

        mutate(&root)
        return (try? JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])) ?? Data()
    }

    static func setString(
        _ key: String,
        _ value: String,
        language: String,
        in root: inout [String: Any]
    ) {
        var strings = root["strings"] as? [String: Any] ?? [:]
        var languageStrings = strings[language] as? [String: Any] ?? [:]
        languageStrings[key] = value
        strings[language] = languageStrings
        root["strings"] = strings
    }
}
