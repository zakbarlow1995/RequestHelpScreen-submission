import Foundation
import Testing
@testable import RequestHelpCore

@Suite("Repeated taps and install fallback")
struct InteractionTests {
    @Test("Only one of several immediate taps starts an action")
    func doubleTapBeginsOnce() async throws {
        let tapGuard = TapGuard(cooldown: 0.5)
        let opener = RecordingURLOpener()
        let start = Date(timeIntervalSince1970: 1_000)

        var opens = 0
        for index in 0..<4 {
            if await tapGuard.begin(at: start.addingTimeInterval(Double(index) * 0.01)) {
                opens += 1
                await opener.open(URL(string: "https://example.com/help")!)
                await tapGuard.end(at: start)
            }
        }

        #expect(opens == 1)
        let urls = await opener.urls
        #expect(urls.count == 1)
    }

    @Test("The cooldown rejects taps that land just after a fast action")
    func cooldownRejectsLateTaps() async {
        let tapGuard = TapGuard(cooldown: 0.5)
        let start = Date(timeIntervalSince1970: 1_000)

        #expect(await tapGuard.begin(at: start))
        await tapGuard.end(at: start)

        #expect(await tapGuard.begin(at: start.addingTimeInterval(0.2)) == false)
        #expect(await tapGuard.begin(at: start.addingTimeInterval(0.6)))
    }

    @Test("A failed in-app App Store page still opens the product page")
    func appStoreFailureFallsBackToProductPage() async {
        let opener = RecordingURLOpener()
        let coordinator = InstallCoordinator(urlOpener: opener)

        await coordinator.openStoreAfterInAppFailure(appStoreID: "1234567890")

        let urls = await opener.urls
        #expect(urls == [URL(string: "https://apps.apple.com/app/id1234567890")!])
    }

    @Test("Without a valid App Store ID the fallback is the store home")
    func appStoreFailureWithoutIDFallsBackHome() async {
        let opener = RecordingURLOpener()
        let coordinator = InstallCoordinator(urlOpener: opener)

        await coordinator.openStoreAfterInAppFailure(appStoreID: nil)

        let urls = await opener.urls
        #expect(urls == [AppStoreLinks.home])
    }
}
