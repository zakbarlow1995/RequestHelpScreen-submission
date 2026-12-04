import Foundation
import RequestHelpCore
import RequestHelpData

enum IntegrationFixtures {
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

    static func data(version: Int) -> Data {
        let root: [String: Any] = [
            "version": version,
            "defaultLanguage": "en",
            "helpUrl": "https://example.com/help",
            "supportPhone": "+1-555-0100",
            "apps": [[
                "bundleId": "com.example.partner",
                "appStoreId": "id1234567890",
                "urlScheme": "examplepartner://",
                "isHelpApp": true,
            ]],
            "strings": ["en": english, "es": spanish],
            "features": ["requestHelp": true],
        ]
        return (try? JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])) ?? Data()
    }
}

struct ImmediateSleeper: AsyncSleeper {
    func sleep(for duration: Duration) async throws {}
}

actor IntegrationRecordingURLOpener: URLOpening {
    private var storage: [URL] = []

    func open(_ url: URL) -> Bool {
        storage.append(url)
        return true
    }

    var urls: [URL] {
        storage
    }
}
