import SwiftUI
import TelemetryDashboardKit

/// Micro-sized `DeviceCard` for the macOS menu-bar drop-down: host name and
/// connection indicator, CPU/GPU/MEM gauges, temperature and power readouts,
/// and the per-core heat strip. Ring sub-labels, the cores caption and the
/// readout tiles are dropped to fit the menu.
public struct MiniMeterCard: View {
    public static let preferredWidth: CGFloat = 260
    public static let maximumHeight: CGFloat = 120

    private static let ringSize: CGFloat = 44
    private static let ringLineWidth: CGFloat = 4.5
    private static let coreStripHeight: CGFloat = 7

    public let name: String
    public let statusText: String
    public let statusTone: Color
    public let sample: TelemetrySample
    public let stale: Bool

    public init(
        name: String,
        statusText: String,
        statusTone: Color,
        sample: TelemetrySample,
        stale: Bool
    ) {
        self.name = name
        self.statusText = statusText
        self.statusTone = statusTone
        self.sample = sample
        self.stale = stale
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(name)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 4)
                DeviceStatusBadge(text: statusText, tone: statusTone)
            }

            HStack(alignment: .top, spacing: 8) {
                DeviceRing(
                    value: sample.cpu,
                    label: "CPU",
                    stale: stale,
                    size: Self.ringSize,
                    lineWidth: Self.ringLineWidth
                )
                DeviceRing(
                    value: sample.gpu,
                    label: "GPU",
                    stale: stale,
                    warning: sample.gpuStuck == true,
                    size: Self.ringSize,
                    lineWidth: Self.ringLineWidth
                )
                DeviceRing(
                    value: PanelFormatting.memoryPercent(usedMB: sample.memUsedMB, totalMB: sample.memTotalMB),
                    label: "MEM",
                    stale: stale,
                    size: Self.ringSize,
                    lineWidth: Self.ringLineWidth
                )
                Spacer(minLength: 6)
                VStack(alignment: .trailing, spacing: 5) {
                    readout("TEMP", value: PanelFormatting.temperature(celsius: sample.temperatureC))
                    readout("POWER", value: PanelFormatting.devicePower(deciWatts: sample.powerDeciwatts))
                }
                .padding(.top, 2)
            }

            if sample.cores.isEmpty {
                Text("NO PER-CORE DATA")
                    .font(.system(size: 7, weight: .bold, design: .rounded))
                    .tracking(0.5)
                    .foregroundStyle(.white.opacity(0.4))
                    .frame(height: Self.coreStripHeight)
            } else {
                CoreHeatStrip(
                    cores: sample.cores,
                    stale: stale,
                    height: Self.coreStripHeight,
                    spacing: 1.5,
                    cornerRadius: 1
                )
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(TelemetryPalette.deviceCardGradient)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
        )
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .combine)
    }

    private func readout(_ title: LocalizedStringKey, value: String) -> some View {
        VStack(alignment: .trailing, spacing: 0) {
            Text(title)
                .font(.system(size: 7.5, weight: .bold, design: .rounded))
                .tracking(0.6)
                .foregroundStyle(.white.opacity(0.55))
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(stale ? TelemetryPalette.muted : .white)
                .lineLimit(1)
        }
    }
}
