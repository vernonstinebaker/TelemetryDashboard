import SwiftUI

/// Ring styled after the physical panel: large value, small sub-reading, and
/// the metric label beneath the 270° arc.
public struct DeviceRing: View {
    public let value: UInt8?
    public let sub: String?
    public let label: String
    public let stale: Bool
    public let warning: Bool
    public let size: CGFloat
    public let lineWidth: CGFloat

    public init(
        value: UInt8?,
        sub: String? = nil,
        label: String,
        stale: Bool = false,
        warning: Bool = false,
        size: CGFloat = 92,
        lineWidth: CGFloat = 7
    ) {
        self.value = value
        self.sub = sub
        self.label = label
        self.stale = stale
        self.warning = warning
        self.size = size
        self.lineWidth = lineWidth
    }

    private var fraction: CGFloat {
        guard let value else { return 0 }
        return CGFloat(value) / 100
    }

    private var accent: Color {
        if stale { return TelemetryPalette.muted.opacity(0.45) }
        if warning { return TelemetryPalette.amber }
        return TelemetryPalette.deviceAccent
    }

    public var body: some View {
        VStack(spacing: 3) {
            ZStack {
                Circle()
                    .trim(from: 0.125, to: 0.875)
                    .stroke(TelemetryPalette.track, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                    .rotationEffect(.degrees(90))
                Circle()
                    .trim(from: 0.125, to: 0.125 + 0.75 * fraction)
                    .stroke(accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(90))
                    .shadow(color: accent.opacity(stale ? 0 : 0.35), radius: lineWidth * 5 / 7)
                VStack(spacing: 0) {
                    Text(PanelFormatting.percent(value))
                        .font(.system(size: size * 0.24, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(TelemetryPalette.ink)
                    if let sub, sub.isEmpty == false {
                        Text(sub)
                            .font(.system(size: size * 0.098, weight: .medium, design: .rounded))
                            .foregroundStyle(TelemetryPalette.muted)
                            .lineLimit(1)
                    }
                }
                .frame(width: size * 0.89)
            }
            .frame(width: size, height: size)
            Text(label.uppercased())
                .font(.system(size: 8.5, weight: .bold, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(TelemetryPalette.muted)
        }
    }
}
