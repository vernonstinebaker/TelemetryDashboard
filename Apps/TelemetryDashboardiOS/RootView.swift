import AppIntents
import SwiftUI
import TelemetryDashboardKit
import TelemetryDashboardUI

struct RootView: View {
    @Environment(DashboardModel.self) private var model
    @State private var showingSettings = false

    private let columns = [GridItem(.adaptive(minimum: 320), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Dashboard")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                        Text("\(model.orderedReadings.count) devices · refreshed every second")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(TelemetryPalette.muted)
                    }

                    LazyVGrid(columns: columns, spacing: 12) {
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
                        }
                        .reorderable()
                    }
                    .reorderContainer(for: DeviceReading.self) { difference in
                        var items = model.orderedReadings
                        items.applyReorder(difference)
                        model.store.reorder(items.map(\.id))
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
