import SwiftUI

public struct DashboardHeaderView: View {
    public let title: String
    public let detail: String
    public let status: String
    public let tone: Color
    public let onRefresh: () -> Void

    public init(
        title: String,
        detail: String,
        status: String,
        tone: Color,
        onRefresh: @escaping () -> Void
    ) {
        self.title = title
        self.detail = detail
        self.status = status
        self.tone = tone
        self.onRefresh = onRefresh
    }

    public var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(TelemetryPalette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(detail)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(TelemetryPalette.muted)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            StatusPill(text: status.uppercased(), tone: tone)
            Button(action: onRefresh) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 14, weight: .semibold))
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("Refresh")
        }
        .padding(.vertical, 4)
    }
}
