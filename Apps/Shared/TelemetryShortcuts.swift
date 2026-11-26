import AppIntents
import Foundation

public struct TelemetryShortcuts: AppShortcutsProvider {
    public static var shortcutTileColor: ShortcutTileColor { .teal }

    public static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: RefreshTelemetryIntent(),
            phrases: [
                "Refresh \(.applicationName) telemetry"
            ],
            shortTitle: "Refresh Telemetry",
            systemImageName: "arrow.triangle.2.circlepath"
        )
    }
}
