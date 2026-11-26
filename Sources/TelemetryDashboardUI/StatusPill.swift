import SwiftUI

public struct StatusPill: View {
    public let text: String
    public let tone: Color

    public init(text: String, tone: Color) {
        self.text = text
        self.tone = tone
    }

    public var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(tone)
                .frame(width: 7, height: 7)
                .shadow(color: tone.opacity(0.8), radius: 4)
            Text(text)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .kerning(0.8)
                .foregroundStyle(tone)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(tone.opacity(0.12), in: Capsule())
        .overlay(Capsule().stroke(tone.opacity(0.25), lineWidth: 1))
    }
}
