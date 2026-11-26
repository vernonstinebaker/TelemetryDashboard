import SwiftUI

/// Ring styled after the physical panel: large value, small sub-reading, and
/// the metric label beneath the 270° arc.
public struct DeviceRing: View {
    public let value: UInt8?
    public let sub: String?
    public let label: String
    public let stale: Bool
    public let warning: Bool

    public init(value: UInt8?, sub: String? = nil, label: String, stale: Bool = false, warning: Bool = false) {
        self.value = value
        self.sub = sub
        self.label = label
        self.stale = stale
        self.warning = warning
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
                    .stroke(TelemetryPalette.track, style: StrokeStyle(lineWidth: 7, lineCap: .butt))
                    .rotationEffect(.degrees(180))
                Circle()
                    .trim(from: 0.125, to: 0.125 + 0.75 * fraction)
                    .stroke(accent, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                    .rotationEffect(.degrees(180))
                    .shadow(color: accent.opacity(stale ? 0 : 0.35), radius: 5)
                VStack(spacing: 0) {
                    Text(PanelFormatting.percent(value))
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(TelemetryPalette.ink)
                    if let sub, sub.isEmpty == false {
                        Text(sub)
                            .font(.system(size: 9, weight: .medium, design: .rounded))
                            .foregroundStyle(TelemetryPalette.muted)
                            .lineLimit(1)
                    }
                }
                .frame(width: 82)
            }
            .frame(width: 92, height: 92)
            Text(label.uppercased())
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(TelemetryPalette.muted)
        }
    }
}
