import Foundation
import RequestHelpCore

/// Launches a partner app. Separate from general URL opening so instalment
/// detection is a named policy rather than an incidental side effect.
protocol AppLaunching: Sendable {
    func launch(_ url: URL) async -> Bool
}

/// What the executor wants the screen to do next. Presentation mapping stays in
/// the view model; the executor only performs side effects.
enum HelpActionOutcome: Equatable {
    case none
    case presentHelpPage(URL)
    case presentInstall
    case presentAppStore(productID: String)
    case openedExternally
}

protocol HelpActionExecuting: Sendable {
    func perform(_ action: HelpAction) async -> HelpActionOutcome
    func performInstall() async -> HelpActionOutcome
    func recoverFromAppStoreFailure() async -> HelpActionOutcome
}

/// Owns the side effects behind a help-screen action: opening the partner app,
/// opening pages and phone links, and choosing between the in-app App Store page
/// and an external fallback.
struct HelpActionExecutor: HelpActionExecuting {
    private let helpApp: PartnerApp?
    private let simulateInstalled: Bool
    private let simulateStoreFailure: Bool
    private let urlOpener: any URLOpening
    private let appLauncher: any AppLaunching
    private let installCoordinator: InstallCoordinator

    init(
        config: HelpConfig,
        simulateInstalled: Bool,
        simulateStoreFailure: Bool,
        urlOpener: any URLOpening,
        appLauncher: any AppLaunching
    ) {
        self.helpApp = config.helpApp
        self.simulateInstalled = simulateInstalled
        self.simulateStoreFailure = simulateStoreFailure
        self.urlOpener = urlOpener
        self.appLauncher = appLauncher
        self.installCoordinator = InstallCoordinator(urlOpener: urlOpener)
    }

    func perform(_ action: HelpAction) async -> HelpActionOutcome {
        switch action {
        case .openApp(let app):
            // Opening also answers "is it installed". A failed launch is the only
            // case where the install sheet is needed.
            let opened: Bool
            if let url = app.launchURL {
                opened = await appLauncher.launch(url)
            } else {
                opened = false
            }
            return !opened && !simulateInstalled ? .presentInstall : .none

        case .openPage(let url):
            return .presentHelpPage(url)

        case .callSupport(let phone):
            if let url = Self.phoneURL(phone) {
                await urlOpener.open(url)
            }
            return .none

        case .noAction:
            return .none
        }
    }

    func performInstall() async -> HelpActionOutcome {
        if simulateStoreFailure {
            await installCoordinator.openStoreAfterInAppFailure(appStoreID: helpApp?.appStoreID)
            return .openedExternally
        }

        if let appStoreID = helpApp?.appStoreID {
            return .presentAppStore(productID: appStoreID)
        }

        await installCoordinator.openStore(appStoreID: nil)
        return .openedExternally
    }

    func recoverFromAppStoreFailure() async -> HelpActionOutcome {
        await installCoordinator.openStoreAfterInAppFailure(appStoreID: helpApp?.appStoreID)
        return .openedExternally
    }

    private static func phoneURL(_ phone: String) -> URL? {
        let sanitized = phone.filter { $0.isNumber || $0 == "+" }
        guard !sanitized.isEmpty else { return nil }
        return URL(string: "tel:\(sanitized)")
    }
}
