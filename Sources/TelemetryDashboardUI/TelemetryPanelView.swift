import SwiftUI
import TelemetryDashboardKit

/// The full 480×480 panel mirrored from the C6 layout, with a modern glassy
/// finish. It scales to its container while preserving the square aspect ratio.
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
                LinearGradient(
                    colors: [Color(white: 0.055), TelemetryPalette.background],
                    startPoint: .top,
                    endPoint: .bottom
                )
                RadialGradient(
                    colors: [TelemetryPalette.green.opacity(0.16), Color.clear],
                    center: .top,
                    startRadius: 0,
                    endRadius: 280 * scale
                )
                VStack(alignment: .leading, spacing: 0) {
                    header(scale: scale)
                    rings
                        .frame(height: 222 * scale)
                    coreCells(scale: scale)
                        .frame(height: 56 * scale)
                    tiles(scale: scale)
                        .frame(height: 142 * scale)
                }
                .padding(.horizontal, PanelGeometry.margin * scale)
                .padding(.top, 14 * scale)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.white.opacity(0.07), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.45), radius: 18, y: 8)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .frame(width: side, height: side)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func header(scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 4 * scale) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 21 * scale, weight: .bold, design: .rounded))
                    .foregroundStyle(stale ? TelemetryPalette.dim : TelemetryPalette.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                StatusPill(text: status.uppercased(), tone: statusColor)
            }
            if let reason, reason.isEmpty == false {
                Text(reason)
                    .font(.system(size: 11 * scale, weight: .medium, design: .rounded))
                    .foregroundStyle(TelemetryPalette.dim)
                    .lineLimit(1)
            }
        }
        .frame(height: 72 * scale, alignment: .top)
    }

    private var statusColor: Color {
        if stale { return TelemetryPalette.dim }
        if warning { return TelemetryPalette.amber }
        return TelemetryPalette.green
    }

    private var memoryPercent: UInt8? {
        guard let used = sample.memUsedMB, let total = sample.memTotalMB, total > 0 else { return nil }
        return UInt8(min(100, (Int(used) * 100) / Int(total)))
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

    private func coreCells(scale: CGFloat) -> some View {
        let cores = Array(sample.cores.prefix(32))
        return Group {
            if cores.isEmpty {
                Text("NO PER-CORE DATA")
                    .font(.system(size: 10 * scale, weight: .bold, design: .rounded))
                    .kerning(1)
                    .foregroundStyle(TelemetryPalette.dim)
                    .frame(maxWidth: .infinity, alignment: .center)
            } else {
                HStack(spacing: PanelGeometry.coreCellsGap) {
                    ForEach(Array(cores.enumerated()), id: \.offset) { _, core in
                        RoundedRectangle(cornerRadius: 3)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        stale ? TelemetryPalette.dim : PanelFormatting.heatColor(percent: core),
                                        stale ? TelemetryPalette.dim.opacity(0.7) : PanelFormatting.heatColor(percent: core).opacity(0.75),
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(maxWidth: .infinity)
                            .frame(height: PanelGeometry.coreCellsHeight * scale)
                    }
                }
            }
        }
    }

    private func tiles(scale: CGFloat) -> some View {
        HStack(spacing: 16 * scale) {
            tile(title: "TEMPERATURE", value: PanelFormatting.temperature(celsius: sample.temperatureC), scale: scale)
            tile(title: "POWER DRAW", value: PanelFormatting.power(deciWatts: sample.powerDeciwatts), scale: scale)
        }
    }

    private func tile(title: String, value: String, scale: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 6 * scale) {
            HStack(spacing: 6 * scale) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(TelemetryPalette.green.opacity(stale ? 0.3 : 0.9))
                    .frame(width: 3 * scale, height: 10 * scale)
                Text(title)
                    .font(.system(size: 10 * scale, weight: .bold, design: .rounded))
                    .kerning(0.9)
                    .foregroundStyle(TelemetryPalette.dim)
            }
            Text(value)
                .font(.system(size: 26 * scale, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(stale ? TelemetryPalette.dim : TelemetryPalette.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16 * scale)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(TelemetryPalette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        )
    }
}
