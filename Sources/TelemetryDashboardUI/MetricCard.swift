import SwiftUI

public struct MetricCard: View {
    public let title: String
    public let value: String
    public let unit: String?
    public let fraction: Double
    public let accent: Color
    public let systemImage: String

    public init(
        title: String,
        value: String,
        unit: String? = nil,
        fraction: Double,
        accent: Color,
        systemImage: String
    ) {
        self.title = title
        self.value = value
        self.unit = unit
        self.fraction = min(1, max(0, fraction))
        self.accent = accent
        self.systemImage = systemImage
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(accent)
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .tracking(0.6)
                    .foregroundStyle(TelemetryPalette.muted)
                Spacer(minLength: 0)
            }
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(TelemetryPalette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if let unit, unit.isEmpty == false {
                    Text(unit)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(TelemetryPalette.muted)
                }
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(TelemetryPalette.track)
                    Capsule()
                        .fill(accent)
                        .frame(width: geometry.size.width * fraction)
                }
            }
            .frame(height: 5)
        }
        .telemetryCard(padding: 16, radius: 18)
        .frame(height: 128, alignment: .top)
    }
}
