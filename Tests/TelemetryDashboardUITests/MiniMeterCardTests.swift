import SwiftUI
import Testing
import TelemetryDashboardKit
@testable import TelemetryDashboardUI

@MainActor
@Suite struct MiniMeterCardTests {
    private func renderedSize(_ sample: TelemetrySample, stale: Bool = false) -> CGSize? {
        let card = MiniMeterCard(
            name: "spark-f276",
            statusText: "via Wi-Fi",
            statusTone: TelemetryPalette.green,
            sample: sample,
            stale: stale
        )
        .frame(width: MiniMeterCard.preferredWidth)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 1
        guard let image = renderer.cgImage else { return nil }
        return CGSize(width: image.width, height: image.height)
    }

    @Test func miniMeterFitsMenuBarBudget() throws {
        let sample = TelemetrySample(
            cpu: 42,
            gpu: 97,
            memUsedMB: 57_000,
            memTotalMB: 69_000,
            temperatureC: 61,
            powerDeciwatts: 867,
            cores: Array(repeating: 70, count: 32),
            host: "spark-f276",
            gpuMHz: 2_405,
            gpuStuck: false
        )
        let size = try #require(renderedSize(sample))
        #expect(size.width == MiniMeterCard.preferredWidth)
        #expect(size.height <= MiniMeterCard.maximumHeight)
    }

    @Test func miniMeterKeepsHeightWhenMetricsAreMissing() throws {
        let full = TelemetrySample(cpu: 10, gpu: 20, memUsedMB: 1_000, memTotalMB: 2_000, cores: [10, 20])
        let fullSize = try #require(renderedSize(full))
        let emptySize = try #require(renderedSize(TelemetrySample(), stale: true))
        #expect(emptySize.height == fullSize.height)
    }
}
