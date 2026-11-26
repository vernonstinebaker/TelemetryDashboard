import SwiftUI
import Testing
@testable import TelemetryDashboardUI

@Suite struct TelemetryPaletteTests {
    @Test func paletteMatchesC6Constants() {
        #expect(TelemetryPalette.green == Color(red: 0x76 / 255, green: 0xB9 / 255, blue: 0x00 / 255))
        #expect(TelemetryPalette.white != .clear)
        #expect(TelemetryPalette.card != .clear)
        #expect(TelemetryPalette.background != .clear)
    }
}
