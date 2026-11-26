import SwiftUI
import TelemetryDashboardKit

/// The full 480×480 panel mirrored from the C6 layout. It scales to its
/// container while preserving the square aspect ratio.
public struct TelemetryPanelView: View {
    public let title: String
    public let status: String
    public let reason: String?
    public let sample: TelemetrySample
    public let stale: Bool
    public let warning: Bool

    public init(
        title: String,
        status: String,
        reason: String? = nil,
        sample: TelemetrySample,
        stale: Bool = false,
        warning: Bool = false
    ) {
        self.title = title
        self.status = status
        self.reason = reason
        self.sample = sample
        self.stale = stale
        self.warning = warning
    }

    public var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let scale = side / PanelGeometry.width
            ZStack(alignment: .topLeading) {
                TelemetryPalette.background
                VStack(alignment: .leading, spacing: 0) {
                    header
                    rings
                        .frame(height: 220 * scale)
                    coreCells
                        .frame(height: 54 * scale)
                    tiles
                        .frame(height: 142 * scale)
                }
                .padding(.horizontal, PanelGeometry.margin * scale)
                .padding(.top, 14 * scale)
            }
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundStyle(stale ? TelemetryPalette.dim : TelemetryPalette.white)
            HStack(spacing: 6) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 10, height: 10)
                Text(status)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(statusColor)
            }
            if let reason, reason.isEmpty == false {
                Text(reason)
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundStyle(TelemetryPalette.dim)
                    .lineLimit(1)
            }
        }
        .frame(height: 70)
    }

    private var memoryPercent: UInt8? {
        guard let used = sample.memUsedMB, let total = sample.memTotalMB, total > 0 else { return nil }
        let fraction = min(100, (Int(used) * 100) / Int(total))
        return UInt8(fraction)
    }

    private var statusColor: Color {
        if stale { return TelemetryPalette.dim }
        if warning { return TelemetryPalette.amber }
        return TelemetryPalette.green
    }

    private var rings: some View {
        HStack(spacing: 0) {
            RingGauge(value: sample.cpu, title: "CPU", stale: stale)
            Spacer(minLength: 0)
            RingGauge(
                value: sample.gpu,
                title: "GPU",
                stale: stale,
                warning: sample.gpuStuck == true
            )
            Spacer(minLength: 0)
            RingGauge(value: memoryPercent, title: "MEM", stale: stale)
        }
    }

    private var coreCells: some View {
        let cores = Array(sample.cores.prefix(32))
        return Group {
            if cores.isEmpty {
                Text(PanelFormatting.missing)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(TelemetryPalette.dim)
            } else {
                HStack(spacing: PanelGeometry.coreCellsGap) {
                    ForEach(Array(cores.enumerated()), id: \.offset) { _, core in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(stale ? TelemetryPalette.dim : PanelFormatting.heatColor(percent: core))
                            .frame(maxWidth: .infinity)
                            .frame(height: PanelGeometry.coreCellsHeight)
                    }
                }
            }
        }
    }

    private var tiles: some View {
        HStack(spacing: 16) {
            tile(title: "TEMP", value: PanelFormatting.temperature(celsius: sample.temperatureC))
            tile(title: "POWER", value: PanelFormatting.power(deciWatts: sample.powerDeciwatts))
        }
    }

    private func tile(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(TelemetryPalette.dim)
            Text(value)
                .font(.system(size: 26, weight: .semibold, design: .rounded))
                .foregroundStyle(stale ? TelemetryPalette.dim : TelemetryPalette.white)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(TelemetryPalette.card, in: RoundedRectangle(cornerRadius: 14))
    }
}
