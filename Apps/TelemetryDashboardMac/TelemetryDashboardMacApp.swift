import AppKit
import SwiftUI

/// AppKit lifecycle, following HealthData's menu-bar app pattern. This keeps
/// the dashboard window and the status item reliable outside Xcode.
@MainActor
@main
final class TelemetryDashboardMacApp: NSObject, NSApplicationDelegate, NSMenuDelegate {
    /// Matches the refresh loop's per-pass device limit.
    private static let maximumMenuMeters = 8

    private let model = DashboardModel()
    private var statusItem: NSStatusItem?
    private var window: NSWindow?
    private var actionItems: [NSMenuItem] = []

    static func main() {
        MainActor.assumeIsolated {
            let app = NSApplication.shared
            let delegate = TelemetryDashboardMacApp()
            app.delegate = delegate
            app.setActivationPolicy(.regular)
            app.run()
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(
            systemSymbolName: "gauge.medium",
            accessibilityDescription: "Telemetry Dashboard"
        )
        let menu = NSMenu()
        menu.delegate = self
        let open = NSMenuItem(
            title: "Open Dashboard",
            action: #selector(openDashboard),
            keyEquivalent: ""
        )
        open.target = self
        let refresh = NSMenuItem(
            title: "Refresh",
            action: #selector(refresh),
            keyEquivalent: "r"
        )
        refresh.target = self
        let quit = NSMenuItem(
            title: "Quit Telemetry",
            action: #selector(quit),
            keyEquivalent: "q"
        )
        quit.target = self
        actionItems = [open, NSMenuItem.separator(), refresh, quit]
        rebuildMenu(menu)
        item.menu = menu
        statusItem = item

        model.start()
        openDashboard()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        rebuildMenu(menu)
    }

    /// One mini-meter per host above the fixed actions; rebuilt on every open
    /// so added or removed devices appear without restarting.
    private func rebuildMenu(_ menu: NSMenu) {
        menu.removeAllItems()
        let readings = model.orderedReadings.prefix(Self.maximumMenuMeters)
        for reading in readings {
            menu.addItem(meterItem(for: reading))
        }
        if readings.isEmpty == false {
            menu.addItem(NSMenuItem.separator())
        }
        for item in actionItems {
            menu.addItem(item)
        }
    }

    private func meterItem(for reading: DeviceReading) -> NSMenuItem {
        let hostingView = NSHostingView(
            rootView: MenuBarMeterView(fallback: reading).environment(model)
        )
        hostingView.frame = NSRect(origin: .zero, size: hostingView.fittingSize)
        hostingView.autoresizingMask = [.width]
        let item = NSMenuItem()
        item.view = hostingView
        return item
    }

    @objc private func openDashboard() {
        if window == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 880, height: 680),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.title = "Telemetry"
            window.minSize = NSSize(width: 720, height: 540)
            let autosaveName = "TelemetryDashboardMainWindow"
            if window.setFrameUsingName(autosaveName) == false {
                window.center()
            }
            window.setFrameAutosaveName(autosaveName)
            window.contentView = NSHostingView(
                rootView: MacDashboardView().environment(model)
            )
            window.isReleasedWhenClosed = false
            self.window = window
        }
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func refresh() {
        Task { await model.refresh() }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        model.stop()
    }
}
