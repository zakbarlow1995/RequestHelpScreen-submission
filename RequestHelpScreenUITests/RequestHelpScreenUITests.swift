//
//  RequestHelpScreenUITests.swift
//  RequestHelpScreenUITests
//

import XCTest

final class RequestHelpScreenUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testInstalledAppShowsPartnerAction() throws {
        let app = launch(demoCase: "app-installed")

        app.buttons["demo.openHelp"].tap()
        let action = app.buttons["requestHelp.primaryAction"]
        XCTAssertTrue(action.waitForExistence(timeout: 10))
        XCTAssertEqual(action.label, "Open partner app")

        action.tap()
        XCTAssertTrue(action.exists)
        XCTAssertFalse(app.buttons["installSheet.install"].exists)
    }

    @MainActor
    func testMissingAppShowsInstallSheet() throws {
        let app = launch(demoCase: "app-not-installed")

        app.buttons["demo.openHelp"].tap()
        let action = app.buttons["requestHelp.primaryAction"]
        XCTAssertTrue(action.waitForExistence(timeout: 10))
        action.tap()

        let install = app.buttons["installSheet.install"]
        XCTAssertTrue(install.waitForExistence(timeout: 10))
        XCTAssertEqual(install.label, "Install app")
        XCTAssertTrue(app.staticTexts["Install partner app"].exists)
    }

    @MainActor
    func testFeatureOffShowsUnavailableWithNoButton() throws {
        let app = launch(demoCase: "feature-off")

        app.buttons["demo.openHelp"].tap()
        XCTAssertTrue(app.staticTexts["Help unavailable"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["requestHelp.primaryAction"].exists)
    }

    @MainActor
    func testAccessibilityTextSizeKeepsPrimaryActionReachable() throws {
        let app = launch(
            demoCase: "long-text",
            extraArguments: [
                "-UIPreferredContentSizeCategoryName",
                "UICTContentSizeCategoryAccessibilityExtraExtraLarge",
            ]
        )

        app.buttons["demo.openHelp"].tap()
        XCTAssertTrue(
            app.staticTexts["Request help with your device financing agreement"]
                .waitForExistence(timeout: 10)
        )

        let action = app.buttons["requestHelp.primaryAction"]
        XCTAssertTrue(action.waitForExistence(timeout: 10))
        app.swipeUp()
        XCTAssertTrue(action.isHittable)
    }

    @MainActor
    func testSpanishLanguageFallsBackForInstallButton() throws {
        let app = launch(demoCase: "spanish", extraArguments: ["-language", "es"])

        app.buttons["demo.openHelp"].tap()
        XCTAssertTrue(app.staticTexts["Solicitar ayuda"].waitForExistence(timeout: 10))
        let action = app.buttons["requestHelp.primaryAction"]
        XCTAssertTrue(action.exists)
        XCTAssertEqual(action.label, "Abrir la app asociada")
    }

    @MainActor
    private func launch(demoCase: String, extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-demoCase", demoCase] + extraArguments
        app.launch()

        XCTAssertTrue(app.buttons["demo.openHelp"].waitForExistence(timeout: 20))
        let lastGood = app.staticTexts["demo.lastGoodConfig"]
        XCTAssertTrue(lastGood.waitForExistence(timeout: 20))
        XCTAssertTrue(lastGood.label.contains("v8"))
        return app
    }
}
