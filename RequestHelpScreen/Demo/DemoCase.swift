import Foundation
import RequestHelpData


/// One scripted demo scenario. Selecting a case resets the last-good baseline to
/// the bundled config, then delivers the case through the mock service so it
/// goes through the real refresh rules.
struct DemoCase: Identifiable {
    let id: String
    let title: String
    let detail: String
    let responses: [MockConfigService.Response]
    let autoRefresh: Bool
    let appInstalled: Bool
    let storeFails: Bool
    let language: String?

    init(
        id: String,
        title: String,
        detail: String,
        responses: [MockConfigService.Response],
        autoRefresh: Bool,
        appInstalled: Bool,
        storeFails: Bool,
        language: String? = nil
    ) {
        self.id = id
        self.title = title
        self.detail = detail
        self.responses = responses
        self.autoRefresh = autoRefresh
        self.appInstalled = appInstalled
        self.storeFails = storeFails
        self.language = language
    }
}
