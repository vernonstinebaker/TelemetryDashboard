import SwiftUI

/// Row of per-core CPU bars coloured by the upstream heat ramp; stale samples
/// render as neutral bars.
public struct CoreHeatStrip: View {
    public let cores: [UInt8]
    public let stale: Bool
    public let height: CGFloat
    public let spacing: CGFloat
    public let cornerRadius: CGFloat

    public init(
        cores: [UInt8],
        stale: Bool,
        height: CGFloat = 10,
        spacing: CGFloat = 2.5,
        cornerRadius: CGFloat = 1.5
    ) {
        self.cores = cores
        self.stale = stale
        self.height = height
        self.spacing = spacing
        self.cornerRadius = cornerRadius
    }

    public var body: some View {
        HStack(spacing: spacing) {
            ForEach(Array(cores.prefix(32).enumerated()), id: \.offset) { _, core in
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(stale ? .white.opacity(0.2) : PanelFormatting.heatColor(percent: core))
                    .frame(maxWidth: .infinity)
                    .frame(height: height)
            }
        }
        .frame(height: height)
    }
}
