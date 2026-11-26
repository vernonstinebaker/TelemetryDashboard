import SwiftUI
import Testing
import TelemetryDashboardKit
@testable import TelemetryDashboardUI

@Suite struct PanelGeometryTests {
    @Test func ringGeometryMatchesC6Constants() {
        #expect(PanelGeometry.width == 480)
        #expect(PanelGeometry.height == 480)
        #expect(PanelGeometry.margin == 22)
        #expect(PanelGeometry.ringRadius == 58)
        #expect(PanelGeometry.ringWidth == 10)
        #expect(PanelGeometry.ringCenters.count == 3)
        #expect(PanelGeometry.ringCenters[1].0 == 240)
    }

    @Test func compactPanelUsesSameSnapshot() {
        let snapshot = WidgetSnapshot(
            writtenAt: Date(),
            deviceID: "spark",
            deviceName: "Spark",
            sample: TelemetrySample(cpu: 7, gpu: 91, temperatureC: 60, powerDeciwatts: 410),
            status: .online
        )
        let view = CompactPanelView(title: "Spark", snapshot: snapshot)
        #expect(view.snapshot == snapshot) // Mirrors the exact snapshot passed to the full panel.
        #expect(PanelFormatting.power(deciWatts: view.snapshot.sample.powerDeciwatts) == "41.0W")
    }
}
