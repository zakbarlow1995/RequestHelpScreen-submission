import Foundation
import Testing
@testable import RequestHelpCore

@Suite("Localisation")
struct LocalizationTests {
    @Test("A Spanish device gets Spanish, with a per-key English fallback")
    func spanishWithEnglishInstallButton() throws {
        let config = try Fixtures.config()
        let strings = config.localizedStrings(preferredLanguages: ["es-ES"])

        #expect(config.resolvedLanguage(preferredLanguages: ["es-ES"]) == "es")
        #expect(strings.title == "Solicitar ayuda")
        #expect(strings.installMessage == "Para obtener ayuda, instala la app asociada.")
        #expect(strings.installButton == "Install app")
    }

    @Test("A French device falls back to the default language")
    func frenchFallsBackToDefault() throws {
        let config = try Fixtures.config()
        let strings = config.localizedStrings(preferredLanguages: ["fr-FR", "en-US"])

        #expect(config.resolvedLanguage(preferredLanguages: ["fr-FR"]) == "en")
        #expect(strings.title == "Request help")
        #expect(strings.installButton == "Install app")
    }

    @Test("A missing key falls back to the default language")
    func missingKeyFallsBack() throws {
        var spanish = Fixtures.spanish
        spanish["message"] = nil
        spanish["title"] = ""

        let config = try HelpConfigDecoder.decode(
            Fixtures.data(strings: ["en": Fixtures.english, "es": spanish])
        )
        let strings = config.localizedStrings(preferredLanguages: ["es"])

        #expect(strings.title == "Request help")
        #expect(strings.message == "Choose how to get help with your device.")
        #expect(strings.openApp == "Abrir la app asociada")
    }

    @Test("Regional languages match their base language")
    func regionalLanguageMatchesBase() throws {
        let config = try Fixtures.config()

        #expect(config.resolvedLanguage(preferredLanguages: ["es_MX"]) == "es")
        #expect(config.resolvedLanguage(preferredLanguages: ["en-GB"]) == "en")
    }

    @Test("The first supported preferred language wins")
    func firstSupportedLanguageWins() throws {
        let config = try Fixtures.config()

        #expect(config.resolvedLanguage(preferredLanguages: ["fr", "es", "en"]) == "es")
    }

    @Test("A region-specific entry is preferred over the base entry")
    func regionSpecificEntryWins() throws {
        var regional = Fixtures.english
        regional["title"] = "Ayuda (MX)"
        let config = try HelpConfigDecoder.decode(
            Fixtures.data(strings: ["en": Fixtures.english, "es": Fixtures.spanish, "es-mx": regional])
        )

        #expect(config.resolvedLanguage(preferredLanguages: ["es-MX"]) == "es-mx")
        #expect(config.localizedStrings(preferredLanguages: ["es-MX"]).title == "Ayuda (MX)")
    }
}
