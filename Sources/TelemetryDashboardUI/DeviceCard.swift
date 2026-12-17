import SwiftUI
import TelemetryDashboardKit

/// One device rendered as a miniature of the physical panel: title/status,
/// three gauges, CPU-core heat strip, and two green device readouts.
public struct DeviceCard: View {
    public let name: String
    public let statusText: String
    public let statusTone: Color
    public let sample: TelemetrySample
    public let stale: Bool
    public let selected: Bool
    public let powerTitle: String
    public let action: () -> Void

    public init(
        name: String,
        statusText: String,
        statusTone: Color,
        sample: TelemetrySample,
        stale: Bool,
        selected: Bool,
        powerTitle: String = "POWER",
        action: @escaping () -> Void
    ) {
        self.name = name
        self.statusText = statusText
        self.statusTone = statusTone
        self.sample = sample
        self.stale = stale
        self.selected = selected
        self.powerTitle = powerTitle
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text(name)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Spacer(minLength: 4)
                    DeviceStatusBadge(text: statusText, tone: statusTone)
                }

                HStack(alignment: .top, spacing: 0) {
                    DeviceRing(value: sample.cpu, label: "CPU", stale: stale, size: 82)
                    Spacer(minLength: 0)
                    DeviceRing(
                        value: sample.gpu,
                        sub: sample.gpuMHz.map { "\($0) MHz" },
                        label: "GPU",
                        stale: stale,
                        warning: sample.gpuStuck == true,
                        size: 82
                    )
                    Spacer(minLength: 0)
                    DeviceRing(
                        value: memoryPercent,
                        sub: memoryText,
                        label: "MEM",
                        stale: stale,
                        size: 82
                    )
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("CPU CORES")
                        .font(.system(size: 8, weight: .bold, design: .rounded))
                        .tracking(0.7)
                        .foregroundStyle(.white.opacity(0.45))
                    if sample.cores.isEmpty {
                        Text("NO PER-CORE DATA")
                            .font(.system(size: 9, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.4))
                            .frame(height: 10)
                    } else {
                        CoreHeatStrip(cores: sample.cores, stale: stale)
                    }
                }

                HStack(spacing: 8) {
                    DeviceTileSmall(title: "DEVICE TEMP", value: PanelFormatting.temperature(celsius: sample.temperatureC))
                    DeviceTileSmall(title: powerTitle, value: PanelFormatting.devicePower(deciWatts: sample.powerDeciwatts))
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(TelemetryPalette.deviceCardGradient)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(
                        selected ? TelemetryPalette.green.opacity(0.9) : Color.white.opacity(0.12),
                        lineWidth: selected ? 1.5 : 1
                    )
            )
            .overlay(alignment: .top) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.05))
                    .frame(height: 1)
                    .padding(.horizontal, 16)
            }
            .shadow(color: .black.opacity(0.4), radius: 12, y: 5)
        }
        .buttonStyle(.plain)
        .frame(height: 258)
    }

    private var memoryPercent: UInt8? {
        PanelFormatting.memoryPercent(usedMB: sample.memUsedMB, totalMB: sample.memTotalMB)
    }

    private var memoryText: String? {
        PanelFormatting.memoryPair(usedMB: sample.memUsedMB, totalMB: sample.memTotalMB)
    }
}
