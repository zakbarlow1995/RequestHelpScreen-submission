import Foundation
import Testing
@testable import RequestHelpCore

@Suite("Config decoding and validation")
struct HelpConfigDecoderTests {
    @Test("A complete config decodes and ignores unknown fields")
    func decodesValidConfig() throws {
        var root = try #require(
            try JSONSerialization.jsonObject(with: Fixtures.data()) as? [String: Any]
        )
        root["unexpected"] = ["nested": true]

        let data = try JSONSerialization.data(withJSONObject: root)
        let config = try HelpConfigDecoder.decode(data)

        #expect(config.version == 7)
        #expect(config.defaultLanguage == "en")
        #expect(config.helpURL?.absoluteString == "https://example.com/help")
        #expect(config.supportPhone == "+1-555-0100")
        #expect(config.helpApp?.bundleID == "com.example.partner")
        #expect(config.helpApp?.appStoreID == "1234567890")
        #expect(config.isRequestHelpEnabled)
    }

    @Test("Blank values and the string null are treated as missing")
    func blankAndNullAreMissing() throws {
        let config = try HelpConfigDecoder.decode(
            Fixtures.data(
                helpURL: "   ",
                supportPhone: "null",
                apps: [[
                    "bundleId": "com.example.partner",
                    "appStoreId": " null ",
                    "urlScheme": "  ",
                    "isHelpApp": true,
                ]]
            )
        )

        #expect(config.helpURL == nil)
        #expect(config.supportPhone == nil)
        #expect(config.helpApp?.appStoreID == nil)
        #expect(config.helpApp?.urlScheme == nil)
        #expect(config.screenState == .available(.openApp(try #require(config.helpApp))))
    }

    @Test("Non-HTTPS URLs are rejected")
    func nonHTTPSURLIsRejected() throws {
        let config = try HelpConfigDecoder.decode(
            Fixtures.data(helpURL: "http://example.com/help", apps: [])
        )

        #expect(config.helpURL == nil)
        #expect(config.screenState == .available(.callSupport("+1-555-0100")))
    }

    @Test("App Store IDs are digits with an optional id prefix")
    func appStoreIDValidation() throws {
        let valid = try HelpConfigDecoder.decode(
            Fixtures.data(apps: [["bundleId": "a.b", "appStoreId": "ID0042", "isHelpApp": true]])
        )
        #expect(valid.helpApp?.appStoreID == "0042")

        for invalid in ["id", "12a34", "1 234", "", "null"] {
            let config = try HelpConfigDecoder.decode(
                Fixtures.data(apps: [["bundleId": "a.b", "appStoreId": invalid, "isHelpApp": true]])
            )
            #expect(config.helpApp?.appStoreID == nil)
        }
    }

    @Test("Missing optional fields use sensible defaults")
    func missingFieldsUseDefaults() throws {
        let config = try HelpConfigDecoder.decode(
            Fixtures.data(
                version: nil,
                helpURL: nil,
                supportPhone: nil,
                apps: nil,
                features: nil
            )
        )

        #expect(config.version == 0)
        #expect(config.helpURL == nil)
        #expect(config.supportPhone == nil)
        #expect(config.apps.isEmpty)
        #expect(config.isRequestHelpEnabled)
    }

    @Test("Entries without a bundle ID are ignored")
    func invalidAppEntriesAreDropped() throws {
        let config = try HelpConfigDecoder.decode(
            Fixtures.data(apps: [
                ["bundleId": " ", "isHelpApp": true],
                ["bundleId": "com.example.valid", "isHelpApp": true],
            ])
        )

        #expect(config.apps.count == 1)
        #expect(config.helpApp?.bundleID == "com.example.valid")
    }

    @Test("Corrupt JSON is rejected")
    func corruptJSONIsRejected() {
        let data = Data("{ \"version\": 9, ".utf8)

        #expect(throws: HelpConfigError.malformedJSON) {
            try HelpConfigDecoder.decode(data)
        }
    }

    @Test("A default language without strings is invalid")
    func missingDefaultLanguageStringsIsRejected() {
        #expect(throws: HelpConfigError.missingStringsForDefaultLanguage) {
            try HelpConfigDecoder.decode(Fixtures.data(defaultLanguage: "de"))
        }
    }

    @Test("A missing required key in the default language is invalid")
    func missingRequiredKeyIsRejected() {
        var english = Fixtures.english
        english["installButton"] = nil

        #expect(throws: HelpConfigError.missingRequiredString(key: "installButton")) {
            try HelpConfigDecoder.decode(Fixtures.data(strings: ["en": english]))
        }
    }
}
