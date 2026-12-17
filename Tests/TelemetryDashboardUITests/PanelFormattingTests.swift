import SwiftUI
import Testing
@testable import TelemetryDashboardUI

@Suite struct PanelFormattingTests {
    @Test func panelFormatsPower() {
        #expect(PanelFormatting.power(deciWatts: 410) == "41.0W")
        #expect(PanelFormatting.power(deciWatts: 5) == "0.5W")
        #expect(PanelFormatting.power(deciWatts: nil) == "--")
    }

    @Test func panelFormatsTemperature() {
        #expect(PanelFormatting.temperature(celsius: 60) == "60°")
        #expect(PanelFormatting.temperature(celsius: -12) == "-12°")
        #expect(PanelFormatting.temperature(celsius: nil) == "--")
    }

    @Test func panelFormatsMemoryAsDecimalGB() {
        #expect(PanelFormatting.decimalGB(megabytes: 46_328) == "46 GB")
        #expect(PanelFormatting.decimalGB(megabytes: nil) == "--")
    }

    @Test func panelRendersMissingAsDash() {
        #expect(PanelFormatting.percent(nil) == "--")
        #expect(PanelFormatting.percent(0) == "0")
        #expect(PanelFormatting.percent(100) == "100")
    }

    @Test func panelHeatBoundaries() {
        // 0 and 54 are green-ish, 55 crosses into the amber interpolation,
        // and 100 stays bounded. Compare channel ordering rather than exact
        // floating-point colours.
        let low = PanelFormatting.heatRGB(percent: 0)
        let boundary = PanelFormatting.heatRGB(percent: 54)
        let high = PanelFormatting.heatRGB(percent: 100)
        #expect(low.green > low.red)
        #expect(boundary.red > low.red)
        #expect(high.red >= boundary.red)
        #expect(high.red >= high.green)
    }
}

@Suite struct MemoryPairTests {
    @Test func memoryPairUsesCompactGB() {
        #expect(PanelFormatting.memoryPair(usedMB: 106_293, totalMB: 130_661) == "106/131 GB")
        #expect(PanelFormatting.memoryPair(usedMB: nil, totalMB: 130_661) == nil)
    }

    @Test func memoryPercentKeepsMissingNil() {
        #expect(PanelFormatting.memoryPercent(usedMB: 57_000, totalMB: 69_000) == 82)
        #expect(PanelFormatting.memoryPercent(usedMB: nil, totalMB: 69_000) == nil)
        #expect(PanelFormatting.memoryPercent(usedMB: 1_000, totalMB: nil) == nil)
        #expect(PanelFormatting.memoryPercent(usedMB: 1_000, totalMB: 0) == nil)
        #expect(PanelFormatting.memoryPercent(usedMB: 80_000, totalMB: 64_000) == 100)
    }
}

@Suite struct DevicePowerTests {
    @Test func devicePowerHidesZeroAndMissing() {
        #expect(PanelFormatting.devicePower(deciWatts: 867) == "86.7W")
        #expect(PanelFormatting.devicePower(deciWatts: 5) == "0.5W")
        #expect(PanelFormatting.devicePower(deciWatts: 0) == "--")
        #expect(PanelFormatting.devicePower(deciWatts: nil) == "--")
    }
}
