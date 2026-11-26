import SwiftUI
import Testing
@testable import TelemetryDashboardUI

@Suite struct TelemetryPaletteTests {
    @Test func paletteMatchesC6Constants() {
        #expect(TelemetryPalette.green == Color(red: 0x76 / 255, green: 0xB9 / 255, blue: 0x00 / 255))
        #expect(TelemetryPalette.background == Color(red: 0x0A / 255, green: 0x0A / 255, blue: 0x0A / 255))
    }
}
