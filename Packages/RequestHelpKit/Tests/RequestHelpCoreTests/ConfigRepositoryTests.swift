import Foundation
import Testing
@testable import RequestHelpCore
import RequestHelpData

@Suite("Refresh concurrency")
struct ConfigRepositoryTests {
    private func makeRepository(
        currentVersion: Int,
        service: ConfigService,
        persistence: ConfigPersistence = InMemoryConfigPersistence(),
        log: HelpEventLog = HelpEventLog()
    ) throws -> ConfigRepository {
        let config = try Fixtures.config(version: currentVersion)
        return ConfigRepository(
            config: config,
            service: service,
            persistence: persistence,
            log: log
        )
    }

    @Test("Two overlapping refreshes: the older one finishing last is ignored")
    func olderRefreshFinishesLast() async throws {
        let service = ScriptedConfigService(steps: [
            .init(Fixtures.data(version: 8), delay: .milliseconds(50)),
            .init(Fixtures.data(version: 6), delay: .milliseconds(250)),
        ])
        let log = HelpEventLog()
        let repository = try makeRepository(currentVersion: 7, service: service, log: log)

        let newer = Task { await repository.refresh() }
        try await Task.sleep(for: .milliseconds(20))
        let older = Task { await repository.refresh() }

        let firstOutcome = await newer.value
        let secondOutcome = await older.value

        #expect(firstOutcome == .applied(version: 8))
        #expect(secondOutcome == .ignoredAsOlder(version: 6))
        #expect(await repository.currentConfig.version == 8)
        #expect(log.events().map(\.event) == [
            .refreshApplied(version: 8),
            .refreshIgnoredAsOlder(version: 6),
        ])
    }

    @Test("A corrupt refresh keeps the last good config and does not save")
    func corruptRefreshKeepsLastGood() async throws {
        let persistence = InMemoryConfigPersistence()
        let service = ScriptedConfigService(steps: [
            .init(Fixtures.data(version: 8)),
            .init(Data("{ \"version\": 9, \"defaultLanguage\": ".utf8)),
        ])
        let log = HelpEventLog()
        let repository = try makeRepository(
            currentVersion: 7,
            service: service,
            persistence: persistence,
            log: log
        )

        #expect(await repository.refresh() == .applied(version: 8))
        #expect(await repository.refresh() == .rejected(.invalidConfig))

        #expect(await repository.currentConfig.version == 8)
        let saved = try #require(persistence.load())
        #expect(try HelpConfigDecoder.decode(saved).version == 8)
        #expect(log.events().map(\.event).last == .refreshRejected(reason: .invalidConfig))
    }

    @Test("An invalid config never replaces the current one")
    func invalidConfigIsRejected() async throws {
        let persistence = InMemoryConfigPersistence()
        let service = ScriptedConfigService(steps: [
            .init(Fixtures.data(defaultLanguage: "de")),
        ])
        let repository = try makeRepository(
            currentVersion: 7,
            service: service,
            persistence: persistence
        )

        #expect(await repository.refresh() == .rejected(.invalidConfig))
        #expect(await repository.currentConfig.version == 7)
        #expect(persistence.load() == nil)
    }

    @Test("A service failure is rejected and keeps the last good config")
    func serviceFailureKeepsLastGood() async throws {
        let service = ScriptedConfigService(steps: [])
        let repository = try makeRepository(currentVersion: 7, service: service)

        #expect(await repository.refresh() == .rejected(.serviceUnavailable))
        #expect(await repository.currentConfig.version == 7)
    }

    @Test("A persistence failure does not apply the config")
    func saveFailureDoesNotApply() async throws {
        let persistence = FailingConfigPersistence()
        let service = ScriptedConfigService(steps: [.init(Fixtures.data(version: 8))])
        let repository = try makeRepository(
            currentVersion: 7,
            service: service,
            persistence: persistence
        )

        #expect(await repository.refresh() == .rejected(.saveFailed))
        #expect(await repository.currentConfig.version == 7)
    }
}

private final class FailingConfigPersistence: ConfigPersistence, @unchecked Sendable {
    struct SaveError: Error {}

    func load() -> Data? { nil }
    func save(_ data: Data) throws { throw SaveError() }
}
