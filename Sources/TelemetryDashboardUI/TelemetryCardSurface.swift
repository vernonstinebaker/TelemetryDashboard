import SwiftUI

public struct TelemetryCardSurface: ViewModifier {
    public var padding: CGFloat
    public var cornerRadius: CGFloat

    public init(padding: CGFloat = 16, cornerRadius: CGFloat = 18) {
        self.padding = padding
        self.cornerRadius = cornerRadius
    }

    public func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(TelemetryPalette.card)
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .strokeBorder(TelemetryPalette.edge.opacity(0.1), lineWidth: 0.5)
                    }
            }
    }
}

extension View {
    public func telemetryCard(padding: CGFloat = 16, radius: CGFloat = 18) -> some View {
        modifier(TelemetryCardSurface(padding: padding, cornerRadius: radius))
    }
}
