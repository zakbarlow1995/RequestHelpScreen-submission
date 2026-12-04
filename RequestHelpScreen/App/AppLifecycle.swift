import SwiftUI

/// Tracks launch and scene transitions explicitly instead of scattering
/// "first time" booleans through `AppModel`.
@MainActor
final class AppLifecycle {
    enum Phase: Equatable {
        case launching
        case foreground
        case background
    }

    private enum LaunchArgumentsState: Equatable {
        case pending
        case applied
    }

    private(set) var phase: Phase = .launching
    private var launchArgumentsState: LaunchArgumentsState = .pending

    /// Returns `true` exactly once, when launch arguments still need applying.
    func beginLaunchArgumentsOnce() -> Bool {
        guard launchArgumentsState == .pending else { return false }
        launchArgumentsState = .applied
        return true
    }

    /// The first activation is covered by the launch refresh or scripted demo
    /// case. Later foreground activations should refresh.
    func shouldRefresh(for scenePhase: ScenePhase) -> Bool {
        switch scenePhase {
        case .active:
            switch phase {
            case .launching:
                phase = .foreground
                return false
            case .foreground:
                return false
            case .background:
                phase = .foreground
                return true
            }
        case .inactive, .background:
            if phase == .foreground {
                phase = .background
            }
            return false
        @unknown default:
            return false
        }
    }
}
