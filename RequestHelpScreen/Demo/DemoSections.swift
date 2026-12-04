import SwiftUI
import RequestHelpCore

struct SimulationControls: View {
    @Bindable var settings: DemoSettings

    var body: some View {
        Section {
            Toggle("Partner app installed", isOn: $settings.simulateInstalled)
            Toggle("App Store page fails", isOn: $settings.simulateStoreFailure)

            Picker("Language", selection: $settings.languageSelection) {
                Text("Device").tag("device")
                Text("English").tag("en")
                Text("Español").tag("es")
                Text("Français").tag("fr")
            }
        } header: {
            Text("Simulation")
        } footer: {
            Text("The partner app doesn't exist on a simulator, so its presence is simulated.")
        }
    }
}

struct DemoCaseList: View {
    let cases: [DemoCase]
    let selectedID: String
    let onSelect: (DemoCase) -> Void

    var body: some View {
        Section {
            ForEach(cases) { demo in
                Button {
                    onSelect(demo)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(demo.title)
                                .foregroundStyle(.primary)
                            Text(demo.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8)
                        if selectedID == demo.id {
                            Image(systemName: "checkmark")
                                .foregroundStyle(.tint)
                                .accessibilityHidden(true)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("demo.case.\(demo.id)")
            }
        } header: {
            Text("Demo configs")
        } footer: {
            Text("Picking a case resets the baseline to the bundled config and delivers the case through the mock service, so it follows the same refresh rules as a real update.")
        }
    }
}

struct EventLogSection: View {
    private let visibleEvents: [LoggedEvent]

    init(events: [LoggedEvent]) {
        visibleEvents = Array(events.suffix(15).reversed())
    }

    var body: some View {
        Section {
            if visibleEvents.isEmpty {
                Text("No events yet.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(visibleEvents) { entry in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.event.summary)
                        Text(entry.timestamp, style: .time)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        } header: {
            Text("Event log")
        }
    }
}
