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

    private var gradient: AngularGradient {
        AngularGradient(
            colors: [accent.opacity(0.65), accent, accent.opacity(0.9)],
            center: .center,
            startAngle: .degrees(135),
            endAngle: .degrees(405)
        )
    }

    public var body: some View {
        ZStack {
            Circle()
                .trim(from: 0.125, to: 0.875)
                .stroke(TelemetryPalette.track, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                .rotationEffect(.degrees(180))

            Circle()
                .trim(from: 0.125, to: 0.125 + 0.75 * fraction)
                .stroke(gradient, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(180))
                .shadow(color: accent.opacity(stale ? 0 : 0.45), radius: 8)
                .animation(.spring(duration: 0.4), value: fraction)

            VStack(spacing: 1) {
                Text(PanelFormatting.percent(value))
                    .font(.system(size: radius * 0.48, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(stale ? TelemetryPalette.dim : TelemetryPalette.white)
                    .contentTransition(.numericText())
                Text(title)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .kerning(1.2)
                    .foregroundStyle(TelemetryPalette.dim)
            }
            .frame(width: radius * 1.55)
        }
        .frame(width: radius * 2, height: radius * 2)
        .accessibilityElement(children: .combine)
    }
}
