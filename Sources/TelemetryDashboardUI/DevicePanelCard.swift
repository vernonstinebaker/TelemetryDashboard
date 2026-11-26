import SwiftUI
import TelemetryDashboardKit

/// A faithful, higher-fidelity replica of the 480×480 device display: title
/// and status, three rings with sub-readings, a CPU-core strip, and two large
/// temperature/power tiles.
public struct DevicePanelCard: View {
    public let title: String
    public let status: String
    public let statusTone: Color
    public let sample: TelemetrySample
    public let stale: Bool

    public init(
        title: String,
        status: String,
        statusTone: Color,
        sample: TelemetrySample,
        stale: Bool
    ) {
        self.title = title
        self.status = status
        self.statusTone = statusTone
        self.sample = sample
        self.stale = stale
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(TelemetryPalette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                StatusPill(text: status.uppercased(), tone: statusTone)
            }

            HStack(alignment: .top, spacing: 0) {
                DeviceRing(
                    value: sample.cpu,
                    label: "CPU",
                    stale: stale
                )
                Spacer(minLength: 0)
                DeviceRing(
                    value: sample.gpu,
                    sub: sample.gpuMHz.map { "\($0) MHz" },
                    label: "GPU",
                    stale: stale,
                    warning: sample.gpuStuck == true
                )
                Spacer(minLength: 0)
                DeviceRing(
                    value: memoryPercent,
                    sub: memoryText,
                    label: "MEM",
                    stale: stale
                )
            }

            VStack(alignment: .leading, spacing: 5) {
                Text("CPU CORES")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(TelemetryPalette.muted)
                HStack(spacing: 3) {
                    if sample.cores.isEmpty {
                        Text("NO PER-CORE DATA")
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                            .foregroundStyle(TelemetryPalette.muted)
                    } else {
                        ForEach(Array(sample.cores.prefix(32).enumerated()), id: \.offset) { _, core in
                            RoundedRectangle(cornerRadius: 2)
                                .fill(stale ? TelemetryPalette.muted.opacity(0.4) : PanelFormatting.heatColor(percent: core))
                                .frame(maxWidth: .infinity)
                                .frame(height: 14)
                        }
                    }
                }
                .frame(height: 14)
            }

            HStack(spacing: 10) {
                DeviceTile(title: "Device temp", value: PanelFormatting.temperature(celsius: sample.temperatureC))
                DeviceTile(title: "Device power", value: PanelFormatting.power(deciWatts: sample.powerDeciwatts))
            }
        }
        .padding(18)
        .background(TelemetryPalette.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(TelemetryPalette.edge.opacity(0.1), lineWidth: 0.5)
        )
        .frame(height: 264)
    }

    private var memoryPercent: UInt8? {
        guard let used = sample.memUsedMB, let total = sample.memTotalMB, total > 0 else { return nil }
        return UInt8(min(100, (Int(used) * 100) / Int(total)))
    }

    private var memoryText: String? {
        guard let used = sample.memUsedMB, let total = sample.memTotalMB else { return nil }
        return "\(used)/\(total) MB"
    }
}
