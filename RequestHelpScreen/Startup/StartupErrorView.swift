import SwiftUI

struct StartupErrorView: View {
    let failure: AppStartupFailure

    var body: some View {
        ContentUnavailableView {
            Label(failure.title, systemImage: "exclamationmark.triangle")
        } description: {
            Text(failure.message)
        }
        .accessibilityIdentifier("startup.error")
    }
}
