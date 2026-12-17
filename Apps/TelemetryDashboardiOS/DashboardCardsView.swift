import SwiftUI
import TelemetryDashboardKit
import TelemetryDashboardUI

struct DashboardCardsView: View {
    @Environment(DashboardModel.self) private var model
    let showsSettingsButton: Bool
    let onSettings: () -> Void

    private let columns = [GridItem(.adaptive(minimum: 320), spacing: 12)]

    var body: some View {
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
                            statusTone: TelemetryPalette.statusTone(
                                for: reading.status,
                                gpuStuck: reading.sample.gpuStuck == true
                            ),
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
            if showsSettingsButton {
                Button("Settings", action: onSettings)
            }
        }
    }
}
