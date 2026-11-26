import SwiftUI
import TelemetryDashboardKit
import TelemetryDashboardUI

struct MacDashboardView: View {
    @Environment(DashboardModel.self) private var model
    @State private var showingSettings = false

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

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
                        Text("SOURCES")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .tracking(0.8)
                    }
                }
                .listStyle(.sidebar)

                VStack(spacing: 6) {
                    Divider()
                    Button { showingSettings = true } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                    .buttonStyle(.plain)
                    Button { NSApplication.shared.terminate(nil) } label: {
                        Label("Quit Telemetry", systemImage: "power")
                    }
                    .buttonStyle(.plain)
                }
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(TelemetryPalette.muted)
                .padding(14)
            }
            .frame(minWidth: 200)
        } detail: {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Dashboard")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                        Text(freshnessDetail)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(TelemetryPalette.muted)
                    }

                    DevicePanelCard(
                        title: model.store.selected?.name ?? "No source",
                        status: model.status.rawValue,
                        statusTone: statusTone,
                        sample: model.sample,
                        stale: model.status != .online
                    )

                    LazyVGrid(columns: columns, spacing: 12) {
                        MetricCard(
                            title: "CPU", value: PanelFormatting.percent(model.sample.cpu),
                            unit: "%", fraction: Double(model.sample.cpu ?? 0) / 100,
                            accent: TelemetryPalette.green, systemImage: "cpu"
                        )
                        MetricCard(
                            title: "GPU", value: PanelFormatting.percent(model.sample.gpu),
                            unit: "%", fraction: Double(model.sample.gpu ?? 0) / 100,
                            accent: TelemetryPalette.teal, systemImage: "square.stack.3d.up"
                        )
                        MetricCard(
                            title: "Memory", value: PanelFormatting.decimalGB(megabytes: model.sample.memUsedMB),
                            fraction: memoryFraction, accent: TelemetryPalette.amber,
                            systemImage: "memorychip"
                        )
                        MetricCard(
                            title: "Temperature", value: PanelFormatting.temperature(celsius: model.sample.temperatureC),
                            fraction: temperatureFraction, accent: TelemetryPalette.green,
                            systemImage: "thermometer.medium"
                        )
                        MetricCard(
                            title: "Power draw", value: PanelFormatting.power(deciWatts: model.sample.powerDeciwatts),
                            fraction: 0, accent: TelemetryPalette.teal, systemImage: "bolt.fill"
                        )
                        MetricCard(
                            title: "GPU clock", value: model.sample.gpuMHz.map(String.init) ?? "--",
                            unit: "MHz", fraction: 0, accent: TelemetryPalette.amber,
                            systemImage: "waveform.path.ecg"
                        )
                        HistoryCard(
                            title: "CPU history", values: model.cpuHistory,
                            caption: "Last \(model.cpuHistory.count) samples · 1 Hz",
                            accent: TelemetryPalette.green
                        )
                        HistoryCard(
                            title: "Core activity", values: model.sample.cores.map(Double.init),
                            caption: model.sample.cores.isEmpty ? "No per-core data" : "\(model.sample.cores.count) cores",
                            accent: TelemetryPalette.teal
                        )
                    }
                }
                .padding(18)
                .frame(minWidth: 580, alignment: .topLeading)
            }
            .background(TelemetryPalette.background)
            .navigationTitle("Telemetry")
            .toolbar {
                Button("Settings") { showingSettings = true }
            }
            .sheet(isPresented: $showingSettings) {
                AgentSettingsView()
                    .frame(minWidth: 440, minHeight: 340)
            }
        }
        .frame(minWidth: 820, minHeight: 620)
    }

    private var statusTone: Color {
        switch model.status {
        case .online: return model.sample.gpuStuck == true ? TelemetryPalette.amber : TelemetryPalette.green
        case .stale: return TelemetryPalette.amber
        case .waiting: return TelemetryPalette.muted
        }
    }

    private var freshnessDetail: String {
        switch model.status {
        case .online: return "Live telemetry from \(model.store.selected?.name ?? "agent")"
        case .stale: return "Feed older than 5 seconds"
        case .waiting: return model.reason ?? "Waiting for an agent"
        }
    }

    private var memoryFraction: Double {
        guard let used = model.sample.memUsedMB, let total = model.sample.memTotalMB, total > 0 else { return 0 }
        return Double(used) / Double(total)
    }

    private var temperatureFraction: Double {
        guard let temp = model.sample.temperatureC else { return 0 }
        return min(1, max(0, Double(temp) / 100))
    }
}
