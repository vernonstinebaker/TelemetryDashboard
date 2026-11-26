import AppIntents
import Foundation
import TelemetryDashboardKit

public struct RefreshTelemetryIntent: AppIntent {
    public static let title: LocalizedStringResource = "Refresh Telemetry"
    public static let description = IntentDescription("Reads the latest telemetry snapshot.")
    public static var supportedModes: IntentModes { .background }

    @Parameter public var device: TelemetryDeviceEntity?

    public init() {}

    public func perform() async throws -> some ProvidesDialog {
        let store = WidgetSnapshotStore(
            directory: AppIdentity.directory() ?? FileManager.default.temporaryDirectory
        )
        let snapshot = store.load()
        let text: String
        if let snapshot {
            let cpu = snapshot.sample.cpu.map(String.init) ?? "--"
            let status = snapshot.status.rawValue
            text = "\(snapshot.deviceName): \(status), CPU \(cpu)%"
        } else {
            text = "No telemetry yet"
        }
        return .result(dialog: IntentDialog(stringLiteral: text))
    }
}
