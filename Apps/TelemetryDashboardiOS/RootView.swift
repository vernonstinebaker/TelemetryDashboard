import AppIntents
import SwiftUI
import TelemetryDashboardKit
import TelemetryDashboardUI

struct RootView: View {
    @Environment(DashboardModel.self) private var model
    @State private var showingSettings = false

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    DashboardHeaderView(
                        title: model.store.selected?.name ?? "No source",
                        detail: model.reason ?? "Live telemetry",
                        status: model.status.rawValue,
                        tone: model.status == .online ? TelemetryPalette.green : TelemetryPalette.muted,
                        onRefresh: {
                            Task {
                                await model.refresh()
                                _ = try? await IntentDonationManager.shared.donate(intent: RefreshTelemetryIntent())
                            }
                        }
                    )

                    Picker("Source", selection: Binding(
                        get: { model.store.selectedID },
                        set: { model.store.select(id: $0) }
                    )) {
                        ForEach(model.store.devices) { device in
                            Text(device.name).tag(device.id)
                        }
                    }
                    .pickerStyle(.segmented)

                    DevicePanelCard(
                        title: model.store.selected?.name ?? "No source",
                        status: model.status.rawValue,
                        statusTone: model.status == .online ? TelemetryPalette.green : TelemetryPalette.muted,
                        sample: model.sample,
                        stale: model.status != .online
                    )

                    LazyVGrid(columns: columns, spacing: 12) {
                        MetricCard(
                            title: "CPU",
                            value: PanelFormatting.percent(model.sample.cpu),
                            unit: "%",
                            fraction: Double(model.sample.cpu ?? 0) / 100,
                            accent: TelemetryPalette.green,
                            systemImage: "cpu"
                        )
                        MetricCard(
                            title: "GPU",
                            value: PanelFormatting.percent(model.sample.gpu),
                            unit: "%",
                            fraction: Double(model.sample.gpu ?? 0) / 100,
                            accent: TelemetryPalette.teal,
                            systemImage: "square.stack.3d.up"
                        )
                        MetricCard(
                            title: "Memory",
                            value: PanelFormatting.decimalGB(megabytes: model.sample.memUsedMB),
                            fraction: memoryFraction,
                            accent: TelemetryPalette.amber,
                            systemImage: "memorychip"
                        )
                        MetricCard(
                            title: "Temperature",
                            value: PanelFormatting.temperature(celsius: model.sample.temperatureC),
                            fraction: 0,
                            accent: TelemetryPalette.green,
                            systemImage: "thermometer.medium"
                        )
                    }
                }
                .padding()
            }
            .background(TelemetryPalette.background)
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

    private var memoryFraction: Double {
        guard let used = model.sample.memUsedMB, let total = model.sample.memTotalMB, total > 0 else { return 0 }
        return Double(used) / Double(total)
    }
}
