import SwiftUI
import TelemetryDashboardUI

struct IOSSourceSidebar: View {
    @Environment(DashboardModel.self) private var model
    let onSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "gauge.medium")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(TelemetryPalette.green)
                Text("Telemetry")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 8)

            List {
                Section {
                    ForEach(model.store.devices) { device in
                        Button {
                            model.store.select(id: device.id)
                        } label: {
                            SourceRow(
                                name: device.name,
                                subtitle: device.endpoint?.host ?? "Built-in source",
                                isLocal: device.source == .localAgent || device.source == .localMac,
                                selected: device.id == model.store.selectedID
                            )
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    Text("DEVICES")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(0.8)
                }
            }
            .listStyle(.sidebar)

            VStack(alignment: .leading, spacing: 6) {
                Divider()
                Button(action: onSettings) {
                    Label("Settings", systemImage: "gearshape")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
            }
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .foregroundStyle(TelemetryPalette.muted)
            .padding(14)
        }
        .navigationTitle("Sources")
    }
}
