import Foundation
import RequestHelpData

enum DemoConfigs {
    static func makeCases(bundledData: Data) -> [DemoCase] {
        let base = DemoJSONBuilder.root(from: bundledData)

        let helpApp: [String: Any] = [
            "bundleId": "com.example.partner",
            "appStoreId": "id1234567890",
            "urlScheme": "examplepartner://",
            "isHelpApp": true,
        ]
        let helpAppWithoutStoreID: [String: Any] = [
            "bundleId": "com.example.partner",
            "urlScheme": "examplepartner://",
            "isHelpApp": true,
        ]

        func refreshed(_ data: Data, delay: Duration = .milliseconds(600)) -> [MockConfigService.Response] {
            [.data(data, delay: delay)]
        }

        return [
            DemoCase(
                id: "app-installed",
                title: "App installed",
                detail: "Valid help app. The partner app opens.",
                responses: refreshed(DemoJSONBuilder.variant(base, apps: [helpApp])),
                autoRefresh: true,
                appInstalled: true,
                storeFails: false
            ),
            DemoCase(
                id: "app-not-installed",
                title: "App not installed",
                detail: "Install sheet. Install opens the App Store product page.",
                responses: refreshed(DemoJSONBuilder.variant(base, apps: [helpApp])),
                autoRefresh: true,
                appInstalled: false,
                storeFails: false
            ),
            DemoCase(
                id: "store-page-fails",
                title: "App Store page fails",
                detail: "The in-app page fails; the product page still opens externally.",
                responses: refreshed(DemoJSONBuilder.variant(base, apps: [helpApp])),
                autoRefresh: true,
                appInstalled: false,
                storeFails: true
            ),
            DemoCase(
                id: "no-app-store-id",
                title: "Install without App Store ID",
                detail: "Install opens the App Store home instead.",
                responses: refreshed(DemoJSONBuilder.variant(base, apps: [helpAppWithoutStoreID])),
                autoRefresh: true,
                appInstalled: false,
                storeFails: false
            ),
            DemoCase(
                id: "help-page",
                title: "Help page",
                detail: "No app: the HTTPS page opens inside the app. Done returns here.",
                responses: refreshed(DemoJSONBuilder.variant(base, apps: [], supportPhone: "+1-555-0100")),
                autoRefresh: true,
                appInstalled: false,
                storeFails: false
            ),
            DemoCase(
                id: "call-support",
                title: "Call support",
                detail: "No app and the http URL is rejected, so the dialer opens.",
                responses: refreshed(
                    DemoJSONBuilder.variant(
                        base,
                        apps: [],
                        helpURL: "http://insecure.example.com/help",
                        supportPhone: "+1-555-0100"
                    )
                ),
                autoRefresh: true,
                appInstalled: false,
                storeFails: false
            ),
            DemoCase(
                id: "no-action",
                title: "No action",
                detail: "Nothing valid: title and message, no button.",
                responses: refreshed(DemoJSONBuilder.variant(base, apps: [], helpURL: nil, supportPhone: nil)),
                autoRefresh: true,
                appInstalled: false,
                storeFails: false
            ),
            DemoCase(
                id: "feature-off",
                title: "Feature off",
                detail: "features.requestHelp is false: Help unavailable, no button.",
                responses: refreshed(DemoJSONBuilder.variant(base, apps: [helpApp], requestHelp: false)),
                autoRefresh: true,
                appInstalled: true,
                storeFails: false
            ),
            DemoCase(
                id: "spanish",
                title: "Spanish device",
                detail: "Spanish strings; Install app falls back to English.",
                responses: refreshed(DemoJSONBuilder.variant(base, apps: [helpApp])),
                autoRefresh: true,
                appInstalled: false,
                storeFails: false,
                language: "es"
            ),
            DemoCase(
                id: "french",
                title: "French device",
                detail: "No French strings, so all text uses the default language.",
                responses: refreshed(DemoJSONBuilder.variant(base, apps: [helpApp])),
                autoRefresh: true,
                appInstalled: true,
                storeFails: false,
                language: "fr"
            ),
            DemoCase(
                id: "long-text",
                title: "Long translations",
                detail: "Long labels for Dynamic Type and wrapping checks.",
                responses: refreshed(DemoJSONBuilder.variant(base, apps: [helpApp], mutate: { root in
                    DemoJSONBuilder.setString(
                        "title",
                        "Request help with your device financing agreement",
                        language: "en",
                        in: &root
                    )
                    DemoJSONBuilder.setString(
                        "message",
                        "Choose how you would like to get help with your device. You can open the partner app, read the help page, or call our support team.",
                        language: "en",
                        in: &root
                    )
                    DemoJSONBuilder.setString(
                        "openApp",
                        "Open the partner app to manage your device",
                        language: "en",
                        in: &root
                    )
                    DemoJSONBuilder.setString(
                        "installButton",
                        "Install the partner app from the App Store",
                        language: "en",
                        in: &root
                    )
                })),
                autoRefresh: true,
                appInstalled: true,
                storeFails: false
            ),
            DemoCase(
                id: "invalid",
                title: "Invalid config",
                detail: "Corrupt refresh is rejected; the last good config stays.",
                responses: refreshed(Data("{ \"version\": 9, ".utf8), delay: .milliseconds(400)),
                autoRefresh: true,
                appInstalled: true,
                storeFails: false
            ),
            DemoCase(
                id: "older-refresh",
                title: "Older refresh finishes last",
                detail: "v8 after 1 s, v6 after 3 s. Tap Refresh now twice quickly.",
                responses: [
                    .data(DemoJSONBuilder.variant(base, apps: [helpApp], version: 8), delay: .seconds(1)),
                    .data(DemoJSONBuilder.variant(base, apps: [helpApp], version: 6), delay: .seconds(3)),
                ],
                autoRefresh: false,
                appInstalled: true,
                storeFails: false
            ),
            DemoCase(
                id: "service-error",
                title: "Service error",
                detail: "The mock service fails; the last good config stays.",
                responses: [.failure(delay: .milliseconds(400))],
                autoRefresh: true,
                appInstalled: true,
                storeFails: false
            ),
        ]
    }

}
