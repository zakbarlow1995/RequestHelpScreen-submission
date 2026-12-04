import StoreKit
import SwiftUI

/// Loads the App Store product page in-app. If it fails (the App Store isn't
/// available on a simulator, for example) the caller opens the store externally.
struct StoreProductView: UIViewControllerRepresentable {
    let productID: String
    let onFinish: () -> Void
    let onFailure: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish, onFailure: onFailure)
    }

    func makeUIViewController(context: Context) -> SKStoreProductViewController {
        let controller = SKStoreProductViewController()
        controller.delegate = context.coordinator

        guard let identifier = Int(productID) else {
            context.coordinator.reportFailureIfNeeded()
            return controller
        }

        controller.loadProduct(
            withParameters: [SKStoreProductParameterITunesItemIdentifier: NSNumber(value: identifier)]
        ) { _, error in
            Task { @MainActor in
                if error == nil {
                    context.coordinator.markLoaded()
                } else {
                    context.coordinator.reportFailureIfNeeded()
                }
            }
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: SKStoreProductViewController, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, SKStoreProductViewControllerDelegate {
        private let onFinish: () -> Void
        private let onFailure: () -> Void
        private var hasLoaded = false
        private var hasReportedFailure = false

        init(onFinish: @escaping () -> Void, onFailure: @escaping () -> Void) {
            self.onFinish = onFinish
            self.onFailure = onFailure
        }

        func markLoaded() {
            hasLoaded = true
        }

        func reportFailureIfNeeded() {
            guard !hasLoaded, !hasReportedFailure else { return }
            hasReportedFailure = true
            onFailure()
        }

        func productViewControllerDidFinish(_ viewController: SKStoreProductViewController) {
            onFinish()
        }
    }
}
