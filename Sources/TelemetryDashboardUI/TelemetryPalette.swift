import SwiftUI
import TelemetryDashboardKit
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

/// Frozen C6 colours for dark mode, paired with light-mode equivalents so the
/// dashboard feels native on both platforms.
public enum TelemetryPalette {
    private static func adaptive(
        light: (Double, Double, Double),
        dark: (Double, Double, Double)
    ) -> Color {
        #if os(iOS)
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: dark.0, green: dark.1, blue: dark.2, alpha: 1)
                : UIColor(red: light.0, green: light.1, blue: light.2, alpha: 1)
        })
        #else
        Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                ? NSColor(red: dark.0, green: dark.1, blue: dark.2, alpha: 1)
                : NSColor(red: light.0, green: light.1, blue: light.2, alpha: 1)
        })
        #endif
    }

    public static let background = adaptive(
        light: (0.965, 0.965, 0.975),
        dark: (0.055, 0.055, 0.06)
    )
    public static let card = adaptive(
        light: (1, 1, 1),
        dark: (0.105, 0.11, 0.12)
    )
    public static let raisedCard = adaptive(
        light: (0.955, 0.955, 0.97),
        dark: (0.14, 0.145, 0.155)
    )
    public static let track = adaptive(
        light: (0.88, 0.88, 0.9),
        dark: (0.19, 0.19, 0.21)
    )
    public static let edge = adaptive(
        light: (0, 0, 0),
        dark: (1, 1, 1)
    )

    public static let green = Color(red: 0x76 / 255, green: 0xB9 / 255, blue: 0x00 / 255)
    public static let amber = Color(red: 0xF0 / 255, green: 0xA0 / 255, blue: 0x30 / 255)
    public static let teal = Color(red: 0.22, green: 0.55, blue: 0.48)
    public static let deviceAccent = Color(red: 0.72, green: 0.88, blue: 0.36)
    public static let deviceTile = Color(red: 0.15, green: 0.24, blue: 0.14)

    public static let ink = adaptive(
        light: (0.11, 0.12, 0.14),
        dark: (0.96, 0.96, 0.97)
    )
    public static let muted = adaptive(
        light: (0.36, 0.38, 0.42),
        dark: (0.66, 0.67, 0.70)
    )

    /// Legacy C6 names retained for the frozen-panel contract.
    public static let white = ink
    public static let dim = muted

    /// Dark device-card surface, shared by dashboard cards and menu-bar meters.
    public static var deviceCardGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 0.105, green: 0.115, blue: 0.125),
                Color(red: 0.055, green: 0.06, blue: 0.065),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Connection-indicator colour for a device's link status.
    public static func statusTone(for status: LinkStatus, gpuStuck: Bool) -> Color {
        switch status {
        case .online:
            return gpuStuck ? amber : green
        case .stale:
            return amber
        case .waiting:
            return muted
        }
    }
}
