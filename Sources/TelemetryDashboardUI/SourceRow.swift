import SwiftUI

public struct SourceRow: View {
    public let name: String
    public let subtitle: String
    public let isLocal: Bool
    public let selected: Bool

    public init(name: String, subtitle: String, isLocal: Bool, selected: Bool) {
        self.name = name
        self.subtitle = subtitle
        self.isLocal = isLocal
        self.selected = selected
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: isLocal ? "desktopcomputer" : "display")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(selected ? TelemetryPalette.green : TelemetryPalette.muted)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(TelemetryPalette.ink)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(TelemetryPalette.muted)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            if selected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(TelemetryPalette.green)
            }
        }
        .padding(.vertical, 6)
    }
}
