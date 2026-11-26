import SwiftUI

/// Compact history card in the style of the HealthData energy card.
public struct HistoryCard: View {
    public let title: String
    public let values: [Double]
    public let caption: String
    public let accent: Color

    public init(title: String, values: [Double], caption: String, accent: Color) {
        self.title = title
        self.values = values
        self.caption = caption
        self.accent = accent
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .tracking(0.6)
                .foregroundStyle(TelemetryPalette.muted)
            HStack(alignment: .bottom, spacing: 3) {
                if values.isEmpty {
                    Text("Waiting for samples")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(TelemetryPalette.muted)
                } else {
                    ForEach(Array(values.enumerated()), id: \.offset) { _, value in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(accent.opacity(0.45 + 0.55 * min(1, max(0, value / 100))))
                            .frame(maxWidth: .infinity)
                            .frame(height: max(4, 44 * min(1, max(0, value / 100))))
                    }
                }
            }
            .frame(height: 48, alignment: .bottom)
            Text(caption)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(TelemetryPalette.muted)
        }
        .telemetryCard(padding: 16, radius: 18)
        .frame(height: 128, alignment: .top)
    }
}
