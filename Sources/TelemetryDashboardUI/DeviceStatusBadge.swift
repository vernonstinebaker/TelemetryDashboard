import SwiftUI

/// Glowing dot plus uppercase connection label, e.g. `● LOCAL`.
public struct DeviceStatusBadge: View {
    public let text: String
    public let tone: Color

    public init(text: String, tone: Color) {
        self.text = text
        self.tone = tone
    }

    public var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(tone)
                .frame(width: 6, height: 6)
                .shadow(color: tone.opacity(0.8), radius: 3)
            Text(text.uppercased())
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(0.5)
                .foregroundStyle(tone)
                .lineLimit(1)
        }
    }
}
