import SwiftUI
import TelemetryDashboardKit

/// Compact three-gauge card: a dense, HealthData-style summary of the live
/// sample instead of a full-screen panel.
public struct RingTrioCard: View {
    public let title: String
    public let status: String
    public let tone: Color
    public let sample: TelemetrySample
    public let stale: Bool

    public init(title: String, status: String, tone: Color, sample: TelemetrySample, stale: Bool) {
        self.title = title
        self.status = status
        self.tone = tone
        self.sample = sample
        self.stale = stale
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title.uppercased())
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .tracking(0.6)
                    .foregroundStyle(TelemetryPalette.muted)
                Spacer(minLength: 0)
                StatusPill(text: status.uppercased(), tone: tone)
            }
            HStack(spacing: 0) {
                RingGauge(
                    value: sample.cpu,
                    title: "CPU",
                    radius: 46,
                    lineWidth: 7,
                    stale: stale
                )
                Spacer(minLength: 0)
                RingGauge(
                    value: sample.gpu,
                    title: "GPU",
                    radius: 46,
                    lineWidth: 7,
                    stale: stale,
                    warning: sample.gpuStuck == true
                )
                Spacer(minLength: 0)
                RingGauge(
                    value: memoryPercent,
                    title: "MEM",
                    radius: 46,
                    lineWidth: 7,
                    stale: stale
                )
            }
        }
        .telemetryCard(padding: 16, radius: 18)
        .frame(height: 158, alignment: .top)
    }

    private var memoryPercent: UInt8? {
        guard let used = sample.memUsedMB, let total = sample.memTotalMB, total > 0 else { return nil }
        return UInt8(min(100, (Int(used) * 100) / Int(total)))
    }
}
