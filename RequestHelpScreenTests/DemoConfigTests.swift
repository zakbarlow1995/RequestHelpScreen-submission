import Foundation
import Testing
import RequestHelpCore
@testable import RequestHelpScreen

@Suite("Demo configs")
struct DemoConfigTests {
    @Test("Every demo case has a unique ID")
    func uniqueIDs() throws {
        let cases = DemoConfigs.makeCases(bundledData: try DemoTestFixtures.bundledData)
        #expect(Set(cases.map(\.id)).count == cases.count)
        #expect(!cases.isEmpty)
    }

    @Test("Feature off shows the unavailable state")
    func featureOff() throws {
        let config = try DemoTestFixtures.config(for: "feature-off")
        #expect(config.screenState == .unavailable)
        let content = config.content(preferredLanguages: ["en"])
        #expect(content.title == "Help unavailable")
        #expect(content.buttonTitle == nil)
    }

    @Test("No app and an https URL opens the help page")
    func helpPage() throws {
        let config = try DemoTestFixtures.config(for: "help-page")
        #expect(config.screenState == .available(.openPage(URL(string: "https://example.com/help")!)))
    }

    @Test("An insecure URL falls through to the support phone")
    func callSupport() throws {
        let config = try DemoTestFixtures.config(for: "call-support")
        #expect(config.screenState == .available(.callSupport("+1-555-0100")))
    }

    @Test("No app, URL or phone leaves no action")
    func noAction() throws {
        let config = try DemoTestFixtures.config(for: "no-action")
        #expect(config.screenState == .available(.noAction))
        #expect(config.content(preferredLanguages: ["en"]).buttonTitle == nil)
    }

    @Test("The install case without an App Store ID has no product page")
    func installWithoutID() throws {
        let config = try DemoTestFixtures.config(for: "no-app-store-id")
        #expect(config.helpApp?.hasValidBundleID == true)
        #expect(config.helpApp?.appStoreID == nil)
    }

    @Test("Spanish strings win while a missing key falls back to English")
    func spanishFallback() throws {
        let content = try DemoTestFixtures.config(for: "spanish")
            .content(preferredLanguages: ["es-MX"])
        #expect(content.title == "Solicitar ayuda")
        #expect(content.buttonTitle == "Abrir la app asociada")
        #expect(content.strings.installButton == "Install app")
    }

    @Test("A French device falls back to the default language")
    func frenchFallback() throws {
        let content = try DemoTestFixtures.config(for: "french")
            .content(preferredLanguages: ["fr-CA"])
        #expect(content.title == "Request help")
        #expect(content.strings.installButton == "Install app")
    }
}
