import SwiftUI
import RequestHelpCore

/// The install sheet's labels all come from the config. For a valid App Store ID
/// the product page loads in-app; if that fails the user is sent to the store
/// externally (product page, or the store home without an ID).
struct InstallSheetView: View {
    let model: HelpScreenModel

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            switch model.installPhase {
            case .prompt:
                prompt
            case .store(let productID):
                StoreProductView(
                    productID: productID,
                    onFinish: { dismiss() },
                    onFailure: {
                        Task {
                            await model.appStorePageFailedToLoad().value
                            dismiss()
                        }
                    }
                )
            }
        }
        .presentationDragIndicator(.visible)
    }

    private var prompt: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(model.content.strings.installTitle)
                    .font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)

                Text(model.content.strings.installMessage)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    Task {
                        let result = await model.installButtonTapped().value
                        if result == .dismissSheet {
                            dismiss()
                        }
                    }
                } label: {
                    Text(model.content.strings.installButton)
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 8)
                .accessibilityIdentifier("installSheet.install")
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color(.systemGroupedBackground))
        .accessibilityIdentifier("installSheet.prompt")
    }
}
