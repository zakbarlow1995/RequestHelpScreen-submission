/// The available scripted scenarios for the demo harness.
struct DemoCatalog {
    let cases: [DemoCase]

    init(cases: [DemoCase]) {
        precondition(!cases.isEmpty, "The demo catalog must contain at least one case.")
        self.cases = cases
    }

    var defaultCase: DemoCase {
        cases[0]
    }

    func demo(withID id: String) -> DemoCase? {
        cases.first { $0.id == id }
    }
}
