import Foundation

/// The single action the Request help screen can offer.
public enum HelpAction: Equatable, Sendable {
    case openApp(PartnerApp)
    case openPage(URL)
    case callSupport(String)
    case noAction
}

public enum HelpScreenState: Equatable, Sendable {
    case available(HelpAction)
    case unavailable
}

/// A fully-resolved snapshot of what the screen should render.
public struct HelpScreenContent: Equatable, Sendable {
    public let state: HelpScreenState
    public let title: String
    public let message: String
    public let buttonTitle: String?
    public let strings: HelpStrings
}

extension HelpConfig {
    /// Feature flag first, then app → page → phone. There is no fallback between
    /// actions once one has been chosen.
    public var screenState: HelpScreenState {
        guard isRequestHelpEnabled else { return .unavailable }

        if let app = apps.first(where: { $0.isHelpApp && $0.hasValidBundleID }) {
            return .available(.openApp(app))
        }
        if let helpURL {
            return .available(.openPage(helpURL))
        }
        if let supportPhone {
            return .available(.callSupport(supportPhone))
        }
        return .available(.noAction)
    }

    public func content(preferredLanguages: [String]) -> HelpScreenContent {
        let strings = localizedStrings(preferredLanguages: preferredLanguages)

        switch screenState {
        case .unavailable:
            return HelpScreenContent(
                state: .unavailable,
                title: strings.unavailableTitle,
                message: strings.unavailableMessage,
                buttonTitle: nil,
                strings: strings
            )
        case .available(let action):
            let buttonTitle: String? = switch action {
            case .openApp: strings.openApp
            case .openPage: strings.openPage
            case .callSupport: strings.callSupport
            case .noAction: nil
            }
            return HelpScreenContent(
                state: .available(action),
                title: strings.title,
                message: strings.message,
                buttonTitle: buttonTitle,
                strings: strings
            )
        }
    }

    /// The partner app the screen can offer, if any.
    public var helpApp: PartnerApp? {
        apps.first(where: { $0.isHelpApp && $0.hasValidBundleID })
    }
}
