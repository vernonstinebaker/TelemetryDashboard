import SwiftUI

/// Frozen C6 geometry. The SwiftUI panel is a faithful re-creation of these
/// constants, not the LVGL renderer, so pixel identity is not claimed.
public enum PanelGeometry {
    public static let width: CGFloat = 480
    public static let height: CGFloat = 480
    public static let margin: CGFloat = 22
    public static let ringRadius: CGFloat = 58
    public static let ringWidth: CGFloat = 10
    public static let ringCenters: [(CGFloat, CGFloat)] = [(92, 150), (240, 150), (388, 150)]
    public static let coreCellsY: CGFloat = 276
    public static let coreCellsHeight: CGFloat = 30
    public static let coreCellsGap: CGFloat = 3
    public static let heatBoundary = 55
}

public enum PanelFormatting {
    public static let missing = "--"

    public static func power(deciWatts: UInt32?) -> String {
        guard let deciWatts else { return missing }
        return "\(deciWatts / 10).\(deciWatts % 10)W"
    }

    /// Device cards show a zero-effective power reading as `--` rather than a
    /// false `0.0W`.
    public static func devicePower(deciWatts: UInt32?) -> String {
        guard let deciWatts, deciWatts > 0 else { return missing }
        return power(deciWatts: deciWatts)
    }

    public static func temperature(celsius: Int16?) -> String {
        guard let celsius else { return missing }
        return "\(celsius)°"
    }

    public static func percent(_ value: UInt8?) -> String {
        guard let value else { return missing }
        return "\(value)"
    }

    public static func decimalGB(megabytes: UInt32?) -> String {
        guard let megabytes else { return missing }
        let rounded = (UInt64(megabytes) + 500) / 1_000
        return "\(rounded) GB"
    }

    /// Compact `used/total GB` for the ring sub-label, e.g. `106/131 GB`.
    public static func memoryPair(usedMB: UInt32?, totalMB: UInt32?) -> String? {
        guard let usedMB, let totalMB else { return nil }
        let used = (UInt64(usedMB) + 500) / 1_000
        let total = (UInt64(totalMB) + 500) / 1_000
        return "\(used)/\(total) GB"
    }

    /// Memory gauge value; `nil` unless both used and a non-zero total are known.
    public static func memoryPercent(usedMB: UInt32?, totalMB: UInt32?) -> UInt8? {
        guard let usedMB, let totalMB, totalMB > 0 else { return nil }
        return UInt8(min(100, (UInt64(usedMB) * 100) / UInt64(totalMB)))
    }

    /// Upstream heat colours: green below 55, interpolating to amber at 100.
    public static func heatRGB(percent: UInt8) -> (red: Double, green: Double, blue: Double) {
        let value = Int(min(percent, 100))
        if value < PanelGeometry.heatBoundary {
            let red = 0x40 + value * (0xE0 - 0x40) / PanelGeometry.heatBoundary
            return (Double(red) / 255, 0xB9 / 255, 0x10 / 255)
        }
        let span = 100 - PanelGeometry.heatBoundary
        let red = 0xE0 + (value - PanelGeometry.heatBoundary) * (0xFF - 0xE0) / span
        let green = 0xB9 - (value - PanelGeometry.heatBoundary) * (0xB9 - 0x30) / span
        return (Double(red) / 255, Double(green) / 255, 0x10 / 255)
    }

    public static func heatColor(percent: UInt8) -> Color {
        let rgb = heatRGB(percent: percent)
        return Color(red: rgb.red, green: rgb.green, blue: rgb.blue)
    }
}
