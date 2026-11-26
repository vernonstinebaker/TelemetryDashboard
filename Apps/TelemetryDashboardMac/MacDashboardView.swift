import SwiftUI
import TelemetryDashboardUI

struct MacDashboardView: View {
    @Environment(DashboardModel.self) private var model
    @State private var showingSettings = false

    var body: some View {
        NavigationSplitView {
            List(model.store.devices) { device in
                Button {
                    model.store.select(id: device.id)
                } label: {
                    Label(device.name, systemImage: device.source == .localMac ? "desktopcomputer" : "display")
                }
            }
            .navigationTitle("Sources")
            .frame(minWidth: 200)
        } detail: {
            VStack(spacing: 16) {
                TelemetryPanelView(
                    title: model.store.selected?.name ?? "No source",
                    status: model.status.rawValue.uppercased(),
                    reason: model.reason,
                    sample: model.sample,
                    stale: model.status != .online,
                    warning: model.sample.gpuStuck == true
                )
                .frame(width: 420, height: 420)
                HStack {
                    Button("Refresh now") {
                        Task { await model.refresh() }
                    }
                    Spacer()
                    Text("Local CPU/memory only: GPU, temperature and power are unavailable on macOS")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
            .navigationTitle("Telemetry")
            .toolbar {
                Button("Settings") { showingSettings = true }
            }
            .sheet(isPresented: $showingSettings) {
                AgentSettingsView()
                    .frame(minWidth: 420, minHeight: 320)
            }
        }
    }
}
