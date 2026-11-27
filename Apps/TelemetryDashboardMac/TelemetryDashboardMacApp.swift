import AppKit
import SwiftUI

/// AppKit lifecycle, following HealthData's menu-bar app pattern. This keeps
/// the dashboard window and the status item reliable outside Xcode.
@MainActor
@main
final class TelemetryDashboardMacApp: NSObject, NSApplicationDelegate {
    private let model = DashboardModel()
    private var statusItem: NSStatusItem?
    private var window: NSWindow?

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
        menu.addItem(open)
        menu.addItem(NSMenuItem.separator())
        menu.addItem(refresh)
        menu.addItem(quit)
        item.menu = menu
        statusItem = item

        model.start()
        openDashboard()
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
