import SwiftUI
import TelemetryDashboardKit

/// Compact widget surface driven by the same snapshot as the full panel.
public struct CompactPanelView: View {
    public let title: String
    public let snapshot: WidgetSnapshot

    public init(title: String, snapshot: WidgetSnapshot) {
        self.title = title
        self.snapshot = snapshot
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(TelemetryPalette.dim)
                Spacer(minLength: 0)
                Text(snapshot.status.rawValue.uppercased())
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(snapshot.status == .online ? TelemetryPalette.green : TelemetryPalette.dim)
            }
            HStack(spacing: 10) {
                metric("CPU", PanelFormatting.percent(snapshot.sample.cpu))
                metric("GPU", PanelFormatting.percent(snapshot.sample.gpu))
                metric("TEMP", PanelFormatting.temperature(celsius: snapshot.sample.temperatureC))
            }
            HStack(spacing: 10) {
                metric("POWER", PanelFormatting.power(deciWatts: snapshot.sample.powerDeciwatts))
                metric("MEM", PanelFormatting.decimalGB(megabytes: snapshot.sample.memUsedMB))
            }
        }
    }

    private func metric(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .medium, design: .rounded))
                .foregroundStyle(TelemetryPalette.dim)
            Text(value)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(TelemetryPalette.white)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
