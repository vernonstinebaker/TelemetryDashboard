import SwiftUI
import Testing
import TelemetryDashboardKit
@testable import TelemetryDashboardUI

@Suite struct TelemetryPaletteTests {
    @Test func paletteMatchesC6Constants() {
        #expect(TelemetryPalette.green == Color(red: 0x76 / 255, green: 0xB9 / 255, blue: 0x00 / 255))
        #expect(TelemetryPalette.white != .clear)
        #expect(TelemetryPalette.card != .clear)
        #expect(TelemetryPalette.background != .clear)
    }

    @Test func statusToneFollowsLinkStatus() {
        #expect(TelemetryPalette.statusTone(for: .online, gpuStuck: false) == TelemetryPalette.green)
        #expect(TelemetryPalette.statusTone(for: .online, gpuStuck: true) == TelemetryPalette.amber)
        #expect(TelemetryPalette.statusTone(for: .stale, gpuStuck: false) == TelemetryPalette.amber)
        #expect(TelemetryPalette.statusTone(for: .waiting, gpuStuck: false) == TelemetryPalette.muted)
    }
}
