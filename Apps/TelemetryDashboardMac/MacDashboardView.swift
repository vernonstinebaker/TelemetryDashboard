import SwiftUI
import TelemetryDashboardKit
import TelemetryDashboardUI

struct MacDashboardView: View {
    @Environment(DashboardModel.self) private var model
    @State private var showingSettings = false

    private let columns = [GridItem(.adaptive(minimum: 300), spacing: 14)]

    var body: some View {
        NavigationSplitView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Image(systemName: "gauge.medium")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(TelemetryPalette.green)
                    Text("Telemetry")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 10)

                List {
                    Section {
                        ForEach(model.store.devices) { device in
                            Button {
                                model.store.select(id: device.id)
                            } label: {
                                SourceRow(
                                    name: device.name,
                                    subtitle: device.endpoint?.host ?? "Built-in source",
                                    isLocal: device.source == .localMac,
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
                    Button { showingSettings = true } label: {
                        Label("Settings", systemImage: "gearshape")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                    Button { NSApplication.shared.terminate(nil) } label: {
                        Label("Quit Telemetry", systemImage: "power")
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(TelemetryPalette.muted)
                .padding(14)
            }
            .frame(minWidth: 210)
        } detail: {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Dashboard")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                        Text("\(model.orderedReadings.count) devices · refreshed every second")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(TelemetryPalette.muted)
                    }

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(model.orderedReadings) { reading in
                            DeviceCard(
                                name: reading.device.name,
                                statusText: reading.statusDetail,
                                statusTone: tone(for: reading),
                                sample: reading.sample,
                                stale: reading.status != .online,
                                selected: reading.device.id == model.store.selectedID,
                                action: { model.store.select(id: reading.device.id) }
                            )
                            .accessibilityIdentifier("device-\(reading.device.id)")
                        }
                        .reorderable()
                    }
                    .reorderContainer(for: DeviceReading.self) { difference in
                        var items = model.orderedReadings
                        items.applyReorder(difference)
                        model.store.reorder(items.map(\.id))
                    }
                }
                .padding(20)
                .frame(minWidth: 620, alignment: .topLeading)
            }
            .background(TelemetryPalette.background)
            .navigationTitle("Telemetry")
            .sheet(isPresented: $showingSettings) {
                AgentSettingsView()
                    .frame(minWidth: 460, minHeight: 420)
            }
        }
        .frame(minWidth: 860, minHeight: 620)
        .preferredColorScheme(.dark)
    }

    private func tone(for reading: DeviceReading) -> Color {
        switch reading.status {
        case .online:
            return reading.sample.gpuStuck == true ? TelemetryPalette.amber : TelemetryPalette.green
        case .stale:
            return TelemetryPalette.amber
        case .waiting:
            return TelemetryPalette.muted
        }
    }
}
