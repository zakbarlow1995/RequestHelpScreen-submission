import Foundation
import Testing
@testable import RequestHelpCore
@testable import RequestHelpData

@Suite("Loading, refresh, saving and language fallback together")
struct ConfigIntegrationTests {
    private let bundled = IntegrationFixtures.data(version: 7)

    @Test("Saved config is shown at launch, newer config is applied and saved")
    func loadRefreshSaveAndLocalize() async throws {
        let saved = IntegrationFixtures.data(version: 8)
        let persistence = InMemoryConfigPersistence(initialData: saved)
        let bootstrap = try ConfigBootstrapper.load(
            bundledData: bundled,
            persistence: persistence
        )

        // Loading prefers the last saved config over the bundled one.
        #expect(bootstrap.config.version == 8)

        let service = MockConfigService(responses: [
            .data(IntegrationFixtures.data(version: 9), delay: .milliseconds(20)),
        ])
        let log = HelpEventLog()
        let repository = ConfigRepository(
            config: bootstrap.config,
            service: service,
            persistence: persistence,
            log: log
        )

        #expect(await repository.refresh() == .applied(version: 9))
        let savedAfterRefresh = try #require(persistence.load())
        #expect(try HelpConfigDecoder.decode(savedAfterRefresh).version == 9)
        #expect(await repository.currentConfig.version == 9)

        // Language fallback: Spanish device, missing installButton on purpose.
        let config = await repository.currentConfig
        let content = config.content(preferredLanguages: ["es-MX"])
        #expect(content.title == "Solicitar ayuda")
        #expect(content.buttonTitle == "Abrir la app asociada")
        #expect(content.strings.installButton == "Install app")

        // Install flow: the in-app page fails, so the product page is opened.
        let opener = IntegrationRecordingURLOpener()
        let coordinator = InstallCoordinator(urlOpener: opener)
        await coordinator.openStoreAfterInAppFailure(appStoreID: config.helpApp?.appStoreID)

        let urls = await opener.urls
        #expect(urls == [URL(string: "https://apps.apple.com/app/id1234567890")!])
        #expect(log.events().map(\.event) == [.refreshApplied(version: 9)])
    }

    @Test("An older scripted response finishing last leaves the newer config in place")
    func overlappingMockResponses() async throws {
        let persistence = InMemoryConfigPersistence()
        let service = MockConfigService(responses: [
            .data(IntegrationFixtures.data(version: 8), delay: .milliseconds(30)),
            .data(IntegrationFixtures.data(version: 6), delay: .milliseconds(150)),
        ])
        let config = try HelpConfigDecoder.decode(bundled)
        let log = HelpEventLog()
        let repository = ConfigRepository(
            config: config,
            service: service,
            persistence: persistence,
            log: log
        )

        let newer = Task { await repository.refresh() }
        try await Task.sleep(for: .milliseconds(10))
        let older = Task { await repository.refresh() }

        #expect(await newer.value == .applied(version: 8))
        #expect(await older.value == .ignoredAsOlder(version: 6))
        #expect(await repository.currentConfig.version == 8)
    }

    @Test("An injected sleeper makes long scripted delays immediate")
    func injectedSleeperRemovesDelay() async throws {
        let persistence = InMemoryConfigPersistence()
        let service = MockConfigService(
            responses: [
                .data(IntegrationFixtures.data(version: 8), delay: .seconds(30)),
            ],
            sleeper: ImmediateSleeper()
        )
        let config = try HelpConfigDecoder.decode(bundled)
        let repository = ConfigRepository(
            config: config,
            service: service,
            persistence: persistence,
            log: HelpEventLog()
        )

        #expect(await repository.refresh() == .applied(version: 8))
        #expect(await repository.currentConfig.version == 8)
    }

    @Test("A corrupt mock response keeps the last good persisted config")
    func corruptMockResponseKeepsSavedConfig() async throws {
        let persistence = InMemoryConfigPersistence()
        let good = IntegrationFixtures.data(version: 8)
        let service = MockConfigService(responses: [
            .data(good),
            .data(Data("not json".utf8), delay: .milliseconds(20)),
        ])
        let config = try HelpConfigDecoder.decode(bundled)
        let log = HelpEventLog()
        let repository = ConfigRepository(
            config: config,
            service: service,
            persistence: persistence,
            log: log
        )

        #expect(await repository.refresh() == .applied(version: 8))
        #expect(await repository.refresh() == .rejected(.invalidConfig))
        #expect(await repository.currentConfig.version == 8)
        #expect(try HelpConfigDecoder.decode(#require(persistence.load())).version == 8)
    }
}
