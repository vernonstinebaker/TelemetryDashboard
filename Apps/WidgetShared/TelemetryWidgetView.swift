import SwiftUI
import TelemetryDashboardUI
import WidgetKit

struct TelemetryWidgetView: View {
    let entry: TelemetryWidgetEntry

    var body: some View {
        Group {
            if let snapshot = entry.snapshot {
                CompactPanelView(title: snapshot.deviceName, snapshot: snapshot)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Telemetry")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                    Text("Open Telemetry Dashboard")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(TelemetryPalette.dim)
                }
            }
        }
        .containerBackground(for: .widget) { TelemetryPalette.background }
    }
}
