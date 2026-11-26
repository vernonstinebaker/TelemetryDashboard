import SwiftUI

/// 270° ring with the gap at the bottom, matching the frozen LVGL arc
/// (rotation 135°, background angles 0–270°). The knob is intentionally absent.
public struct RingGauge: View {
    public let value: UInt8?
    public let title: String
    public let radius: CGFloat
    public let lineWidth: CGFloat
    public let stale: Bool
    public let warning: Bool

    public init(
        value: UInt8?,
        title: String,
        radius: CGFloat = PanelGeometry.ringRadius,
        lineWidth: CGFloat = PanelGeometry.ringWidth,
        stale: Bool = false,
        warning: Bool = false
    ) {
        self.value = value
        self.title = title
        self.radius = radius
        self.lineWidth = lineWidth
        self.stale = stale
        self.warning = warning
    }

    private var fraction: CGFloat {
        guard let value else { return 0 }
        return CGFloat(value) / 100
    }

    private var accent: Color {
        if stale { return TelemetryPalette.dim }
        if warning { return TelemetryPalette.amber }
        return TelemetryPalette.green
    }

    public var body: some View {
        ZStack {
            Circle()
                .trim(from: 0.125, to: 0.875)
                .stroke(TelemetryPalette.track, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                .rotationEffect(.degrees(180))
            Circle()
                .trim(from: 0.125, to: 0.125 + 0.75 * fraction)
                .stroke(accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                .rotationEffect(.degrees(180))
            VStack(spacing: 2) {
                Text(PanelFormatting.percent(value))
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .foregroundStyle(stale ? TelemetryPalette.dim : TelemetryPalette.white)
                Text(title)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(TelemetryPalette.dim)
            }
        }
        .frame(width: radius * 2, height: radius * 2)
    }
}
