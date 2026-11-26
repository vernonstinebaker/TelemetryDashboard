import AppIntents
import SwiftUI
import TelemetryDashboardKit
import TelemetryDashboardUI

struct RootView: View {
    @Environment(DashboardModel.self) private var model
    @State private var showingSettings = false

    var body: some View {
        NavigationStack {
            List {
                Section("Sources") {
                    ForEach(model.store.devices) { device in
                        Button {
                            model.store.select(id: device.id)
                        } label: {
                            HStack {
                                Image(systemName: device.source == .localMac ? "desktopcomputer" : "display")
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(device.name)
                                    Text(device.source.rawValue)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if device.id == model.store.selectedID {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(.green)
                                }
                            }
                        }
                    }
                }
                Section("Panel") {
                    TelemetryPanelView(
                        title: model.store.selected?.name ?? "No source",
                        status: model.status.rawValue.uppercased(),
                        reason: model.reason,
                        sample: model.sample,
                        stale: model.status != .online,
                        warning: model.sample.gpuStuck == true
                    )
                    .frame(height: 360)
                    Button("Refresh") {
                        Task {
                            await model.refresh()
                            _ = try? await IntentDonationManager.shared.donate(intent: RefreshTelemetryIntent())
                        }
                    }
                }
            }
            .navigationTitle("Telemetry")
            .toolbar {
                Button("Settings") { showingSettings = true }
            }
            .sheet(isPresented: $showingSettings) {
                NavigationStack {
                    AgentSettingsView()
                        .navigationTitle("Settings")
                        .toolbar {
                            Button("Done") { showingSettings = false }
                        }
                }
            }
        }
    }
}
