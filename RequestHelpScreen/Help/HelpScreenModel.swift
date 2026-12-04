import Foundation
import Observation
import RequestHelpCore

enum HelpPresentation: Identifiable, Equatable {
    case helpPage(URL)
    case install

    var id: String {
        switch self {
        case .helpPage(let url): "page-\(url.absoluteString)"
        case .install: "install"
        }
    }
}

enum InstallPhase: Equatable {
    case prompt
    case store(productID: String)
}

enum InstallTapResult: Equatable {
    case remainInSheet
    case dismissSheet
}

/// Per-screen presentation state. The config snapshot is captured in `init`, so
/// a refresh that lands while this screen is open cannot change what it shows.
///
/// Side effects live in `HelpActionExecuting`; this model only gates taps and
/// maps outcomes onto presentation state.
@Observable
@MainActor
final class HelpScreenModel {
    let content: HelpScreenContent
    var presentation: HelpPresentation?
    private(set) var installPhase: InstallPhase = .prompt

    // One guard per action entry point: a tap that opens the install sheet must
    // not block the Install button the user taps next.
    @ObservationIgnored private let actionTapGuard: TapGuard
    @ObservationIgnored private let installTapGuard: TapGuard
    @ObservationIgnored private let executor: any HelpActionExecuting
    @ObservationIgnored private let log: HelpEventLogging

    init(
        content: HelpScreenContent,
        executor: any HelpActionExecuting,
        log: HelpEventLogging,
        actionTapGuard: TapGuard = TapGuard(),
        installTapGuard: TapGuard = TapGuard()
    ) {
        self.content = content
        self.executor = executor
        self.log = log
        self.actionTapGuard = actionTapGuard
        self.installTapGuard = installTapGuard
    }

    convenience init(
        config: HelpConfig,
        preferredLanguages: [String],
        simulateInstalled: Bool,
        simulateStoreFailure: Bool,
        urlOpener: any URLOpening,
        appLauncher: any AppLaunching,
        log: HelpEventLogging,
        actionTapGuard: TapGuard = TapGuard(),
        installTapGuard: TapGuard = TapGuard()
    ) {
        self.init(
            content: config.content(preferredLanguages: preferredLanguages),
            executor: HelpActionExecutor(
                config: config,
                simulateInstalled: simulateInstalled,
                simulateStoreFailure: simulateStoreFailure,
                urlOpener: urlOpener,
                appLauncher: appLauncher
            ),
            log: log,
            actionTapGuard: actionTapGuard,
            installTapGuard: installTapGuard
        )
    }

    @discardableResult
    func primaryButtonTapped() -> Task<Void, Never> {
        Task { await performPrimaryAction() }
    }

    @discardableResult
    func installButtonTapped() -> Task<InstallTapResult, Never> {
        Task { await performInstall() }
    }

    /// Called when the in-app store page fails. The sheet dismisses itself after
    /// the external fallback has been opened.
    @discardableResult
    func appStorePageFailedToLoad() -> Task<Void, Never> {
        Task { _ = await executor.recoverFromAppStoreFailure() }
    }

    // MARK: - Actions

    private func performPrimaryAction() async {
        guard await actionTapGuard.begin() else {
            log.record(.tapIgnored)
            return
        }

        if case .available(let action) = content.state {
            apply(await executor.perform(action))
        }

        await actionTapGuard.end()
    }

    private func performInstall() async -> InstallTapResult {
        guard await installTapGuard.begin() else {
            log.record(.tapIgnored)
            return .remainInSheet
        }

        let outcome = await executor.performInstall()
        let result: InstallTapResult

        switch outcome {
        case .presentAppStore(let productID):
            installPhase = .store(productID: productID)
            result = .remainInSheet
        case .openedExternally:
            installPhase = .prompt
            result = .dismissSheet
        case .none, .presentHelpPage, .presentInstall:
            result = .remainInSheet
        }

        await installTapGuard.end()
        return result
    }

    private func apply(_ outcome: HelpActionOutcome) {
        switch outcome {
        case .none:
            break
        case .presentHelpPage(let url):
            presentation = .helpPage(url)
        case .presentInstall:
            installPhase = .prompt
            presentation = .install
        case .presentAppStore(let productID):
            installPhase = .store(productID: productID)
        case .openedExternally:
            break
        }
    }
}
