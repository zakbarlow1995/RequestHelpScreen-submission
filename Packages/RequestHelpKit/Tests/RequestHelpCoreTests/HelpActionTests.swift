import Foundation
import Testing
@testable import RequestHelpCore

@Suite("Action selection")
struct HelpActionTests {
    @Test("A valid help app wins over the page and phone")
    func helpAppWins() throws {
        let config = try Fixtures.config()
        let action = config.content(preferredLanguages: ["en"]).buttonTitle

        #expect(config.screenState == .available(.openApp(try #require(config.helpApp))))
        #expect(action == "Open partner app")
    }

    @Test("The first isHelpApp entry is used, not a later one")
    func firstHelpAppWins() throws {
        let config = try HelpConfigDecoder.decode(Fixtures.data(apps: [
            ["bundleId": "com.example.second", "isHelpApp": false],
            ["bundleId": "com.example.first", "isHelpApp": true],
            ["bundleId": "com.example.third", "isHelpApp": true],
        ]))

        #expect(config.helpApp?.bundleID == "com.example.first")
    }

    @Test("Without an app the HTTPS page is used")
    func pageWinsOverPhone() throws {
        let config = try Fixtures.config(apps: [])

        #expect(config.screenState == .available(.openPage(URL(string: "https://example.com/help")!)))
        #expect(config.content(preferredLanguages: ["en"]).buttonTitle == "Open help page")
    }

    @Test("Without an app or page the phone number is used")
    func phoneIsLast() throws {
        let config = try Fixtures.config(helpURL: "ftp://example.com", apps: [])

        #expect(config.screenState == .available(.callSupport("+1-555-0100")))
        #expect(config.content(preferredLanguages: ["en"]).buttonTitle == "Call support")
    }

    @Test("No valid action produces title and message with no button")
    func noActionHasNoButton() throws {
        let config = try Fixtures.config(helpURL: nil, supportPhone: nil, apps: [])

        #expect(config.screenState == .available(.noAction))
        let content = config.content(preferredLanguages: ["en"])
        #expect(content.title == "Request help")
        #expect(content.message == "Choose how to get help with your device.")
        #expect(content.buttonTitle == nil)
    }

    @Test("The feature flag shows the unavailable state with no button")
    func featureOffShowsUnavailable() throws {
        let config = try Fixtures.config(requestHelp: false)
        let content = config.content(preferredLanguages: ["en"])

        #expect(config.screenState == .unavailable)
        #expect(content.title == "Help unavailable")
        #expect(content.message == "Request help isn't available right now.")
        #expect(content.buttonTitle == nil)
    }
}
