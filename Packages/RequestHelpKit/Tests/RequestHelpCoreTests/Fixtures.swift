import Foundation
@testable import RequestHelpCore

enum Fixtures {
    static let english: [String: String] = [
        "title": "Request help",
        "message": "Choose how to get help with your device.",
        "openApp": "Open partner app",
        "openPage": "Open help page",
        "callSupport": "Call support",
        "installTitle": "Install partner app",
        "installMessage": "To get help, install the partner app.",
        "installButton": "Install app",
        "unavailableTitle": "Help unavailable",
        "unavailableMessage": "Request help isn't available right now.",
    ]

    /// Missing `installButton` on purpose.
    static let spanish: [String: String] = [
        "title": "Solicitar ayuda",
        "message": "Elige cómo obtener ayuda con tu dispositivo.",
        "openApp": "Abrir la app asociada",
        "openPage": "Abrir la página de ayuda",
        "callSupport": "Llamar a soporte",
        "installTitle": "Instala la app asociada",
        "installMessage": "Para obtener ayuda, instala la app asociada.",
        "unavailableTitle": "Ayuda no disponible",
        "unavailableMessage": "Solicitar ayuda no está disponible en este momento.",
    ]

    static var helpApp: [String: Any] {
        [
            "bundleId": "com.example.partner",
            "appStoreId": "id1234567890",
            "urlScheme": "examplepartner://",
            "isHelpApp": true,
        ]
    }

    static func data(
        version: Int? = 7,
        defaultLanguage: String? = "en",
        helpURL: String? = "https://example.com/help",
        supportPhone: String? = "+1-555-0100",
        apps: [[String: Any]]? = [helpApp],
        strings: [String: [String: String]]? = ["en": english, "es": spanish],
        features: [String: Any]? = ["requestHelp": true]
    ) -> Data {
        var root: [String: Any] = [:]
        if let version { root["version"] = version }
        if let defaultLanguage { root["defaultLanguage"] = defaultLanguage }
        if let helpURL { root["helpUrl"] = helpURL }
        if let supportPhone { root["supportPhone"] = supportPhone }
        if let apps { root["apps"] = apps }
        if let strings { root["strings"] = strings }
        if let features { root["features"] = features }
        return (try? JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])) ?? Data()
    }

    static func config(
        version: Int? = 7,
        helpURL: String? = "https://example.com/help",
        supportPhone: String? = "+1-555-0100",
        apps: [[String: Any]]? = [helpApp],
        requestHelp: Bool? = true
    ) throws -> HelpConfig {
        let features = requestHelp.map { ["requestHelp": $0] }
        return try HelpConfigDecoder.decode(
            data(
                version: version,
                helpURL: helpURL,
                supportPhone: supportPhone,
                apps: apps,
                features: features
            )
        )
    }
}

actor RecordingURLOpener: URLOpening {
    private var storage: [URL] = []

    func open(_ url: URL) -> Bool {
        storage.append(url)
        return true
    }

    var urls: [URL] {
        storage
    }
}

actor ScriptedConfigService: ConfigService {
    struct Step: Sendable {
        let data: Data
        let delay: Duration

        init(_ data: Data, delay: Duration = .zero) {
            self.data = data
            self.delay = delay
        }
    }

    enum ServiceError: Error {
        case exhausted
    }

    private var steps: [Step]

    init(steps: [Step]) {
        self.steps = steps
    }

    func fetchConfigData() async throws -> Data {
        guard !steps.isEmpty else { throw ServiceError.exhausted }
        let step = steps.removeFirst()
        if step.delay > .zero {
            try await Task.sleep(for: step.delay)
        }
        return step.data
    }
}
