import SwiftUI
import RequestHelpCore

/// The demo screen: pick a scripted config, pull to refresh, then open Request help.
struct DemoView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        Form {
            Section {
                LabeledContent("Last refresh", value: app.store.lastOutcome?.summary ?? "—")
                Text("Last good config: v\(app.store.latest.version)")
                    .accessibilityIdentifier("demo.lastGoodConfig")
            } header: {
                Text("Status")
            }

            Section {
                NavigationLink(value: AppRoute.help(app.helpSnapshot)) {
                    Label("Open Request help", systemImage: "lifepreserver")
                }
                .accessibilityIdentifier("demo.openHelp")
            } header: {
                Text("Request help")
            } footer: {
                Text("The screen captures the current config when it opens. A refresh that finishes while it is on screen is used the next time you open it.")
            }

            SimulationControls(settings: app.settings)

            DemoCaseList(
                cases: app.catalog.cases,
                selectedID: app.settings.selectedDemoID
            ) { demo in
                Task { await app.select(demo) }
            }

            Section {
                // Deliberately stays enabled while a refresh is running: tapping it
                // again starts a second, overlapping refresh, which is the case the
                // older-refresh demo and the repository tests exercise.
                Button(app.store.isRefreshing ? "Refreshing…" : "Refresh now") {
                    app.store.startRefresh()
                }
            } header: {
                Text("Refresh")
            } footer: {
                Text("Pull to refresh, or use the button. Refreshes can overlap; an older or corrupt response never replaces a newer good config.")
            }

            EventLogSection(events: app.store.events)
        }
        .navigationTitle("Request help demo")
        .navigationDestination(for: AppRoute.self) { route in
            switch route {
            case .help(let snapshot):
                HelpView(model: app.makeHelpScreenModel(for: snapshot))
            }
        }
        .refreshable {
            await app.store.refreshNow()
            app.store.refreshEvents()
        }
        .onAppear {
            app.store.refreshEvents()
        }
    }
}
