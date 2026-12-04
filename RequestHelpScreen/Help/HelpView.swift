import SwiftUI
import RequestHelpCore

/// The Request help screen. All four states share the same layout; only the
/// single button changes.
struct HelpView: View {
    @State private var model: HelpScreenModel

    init(model: HelpScreenModel) {
        _model = State(initialValue: model)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(model.content.title)
                    .font(.largeTitle.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)

                Text(model.content.message)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if let buttonTitle = model.content.buttonTitle {
                    Button {
                        model.primaryButtonTapped()
                    } label: {
                        Text(buttonTitle)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.top, 8)
                    .accessibilityIdentifier("requestHelp.primaryAction")
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier("requestHelp.screen")
        .sheet(item: $model.presentation) { presentation in
            switch presentation {
            case .helpPage(let url):
                SafariView(url: url)
                    .ignoresSafeArea()
            case .install:
                InstallSheetView(model: model)
            }
        }
    }
}

#Preview("Open page") {
    NavigationStack {
        HelpView(model: HelpScreenModel(
            config: try! HelpConfigDecoder.decode(Data(
                """
                {
                  "version": 1,
                  "defaultLanguage": "en",
                  "helpUrl": "https://example.com/help",
                  "strings": {
                    "en": {
                      "title": "Request help",
                      "message": "Choose how to get help with your device.",
                      "openApp": "Open partner app",
                      "openPage": "Open help page",
                      "callSupport": "Call support",
                      "installTitle": "Install partner app",
                      "installMessage": "To get help, install the partner app.",
                      "installButton": "Install app",
                      "unavailableTitle": "Help unavailable",
                      "unavailableMessage": "Request help isn't available right now."
                    }
                  }
                }
                """.utf8
            )),
            preferredLanguages: ["en"],
            simulateInstalled: true,
            simulateStoreFailure: false,
            urlOpener: LoggingURLOpener(),
            appLauncher: LoggingAppLauncher(),
            log: HelpEventLog()
        ))
    }
}

private struct LoggingURLOpener: URLOpening {
    func open(_ url: URL) async -> Bool { true }
}

private struct LoggingAppLauncher: AppLaunching {
    func launch(_ url: URL) async -> Bool { true }
}
