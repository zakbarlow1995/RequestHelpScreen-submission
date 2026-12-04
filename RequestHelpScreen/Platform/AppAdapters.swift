import UIKit
import RequestHelpCore

/// Opens URLs with the system. On the simulator the App Store and dialer links
/// simply fail to open, which is expected and logged by the fake in tests.
@MainActor
struct SystemURLOpener: URLOpening {
    func open(_ url: URL) async -> Bool {
        await UIApplication.shared.open(url)
    }
}

/// Launches a partner app through its custom URL scheme. Kept separate from
/// general URL opening so the "is the app installed?" policy is explicit and
/// can be replaced without changing the action executor.
@MainActor
struct SystemAppLauncher: AppLaunching {
    func launch(_ url: URL) async -> Bool {
        await UIApplication.shared.open(url)
    }
}
