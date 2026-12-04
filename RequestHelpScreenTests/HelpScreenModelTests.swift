import Foundation
import Testing
import RequestHelpCore
@testable import RequestHelpScreen

@Suite("Help screen interaction")
struct HelpScreenModelTests {
    @Test("Rapid taps on the primary action open the app only once")
    @MainActor
    func rapidTapsOpenOnce() async throws {
        let opener = AttemptRecordingURLOpener()
        let fixedDate = Date(timeIntervalSince1970: 1_000)
        let model = HelpScreenModel(
            config: try DemoTestFixtures.config(for: "call-support"),
            preferredLanguages: ["en"],
            simulateInstalled: true,
            simulateStoreFailure: false,
            urlOpener: opener,
            appLauncher: FailingAppLauncher(),
            log: HelpEventLog(),
            actionTapGuard: TapGuard(cooldown: .infinity, clock: { fixedDate })
        )

        let taps = (0..<3).map { _ in model.primaryButtonTapped() }
        for tap in taps {
            await tap.value
        }

        let urls = await opener.urls
        #expect(urls.count == 1)
        #expect(urls.first?.scheme == "tel")
    }

    @Test("The install action is not blocked by the action that opened the sheet")
    @MainActor
    func installTapAfterSheetOpens() async throws {
        let opener = RecordingURLOpener()
        let model = HelpScreenModel(
            config: try DemoTestFixtures.config(for: "app-not-installed"),
            preferredLanguages: ["en"],
            simulateInstalled: false,
            simulateStoreFailure: false,
            urlOpener: opener,
            appLauncher: FailingAppLauncher(),
            log: HelpEventLog()
        )

        await model.primaryButtonTapped().value
        #expect(model.presentation == .install)

        let result = await model.installButtonTapped().value
        #expect(result == .remainInSheet)
        #expect(model.installPhase == .store(productID: "1234567890"))
    }

    @Test("A needed install opens the sheet rather than a failed app launch")
    @MainActor
    func missingAppShowsInstallSheet() async throws {
        let opener = RecordingURLOpener()
        let model = HelpScreenModel(
            config: try DemoTestFixtures.config(for: "app-not-installed"),
            preferredLanguages: ["en"],
            simulateInstalled: false,
            simulateStoreFailure: false,
            urlOpener: opener,
            appLauncher: FailingAppLauncher(),
            log: HelpEventLog()
        )

        await model.primaryButtonTapped().value

        #expect(model.presentation == .install)
        let urls = await opener.urls
        #expect(urls.isEmpty)
    }

    @Test("A store failure dismisses the sheet after the external fallback")
    @MainActor
    func storeFailureDismissesInstallSheet() async throws {
        let opener = RecordingURLOpener()
        let model = HelpScreenModel(
            config: try DemoTestFixtures.config(for: "store-page-fails"),
            preferredLanguages: ["en"],
            simulateInstalled: false,
            simulateStoreFailure: true,
            urlOpener: opener,
            appLauncher: FailingAppLauncher(),
            log: HelpEventLog()
        )

        await model.primaryButtonTapped().value
        #expect(model.presentation == .install)

        let result = await model.installButtonTapped().value
        #expect(result == .dismissSheet)

        let urls = await opener.urls
        #expect(urls == [URL(string: "https://apps.apple.com/app/id1234567890")!])
    }
}
