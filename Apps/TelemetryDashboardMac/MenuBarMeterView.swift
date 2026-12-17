import SwiftUI
import TelemetryDashboardKit
import TelemetryDashboardUI

/// One host's mini-meter inside the status-item menu. It reads the live
/// reading from the model, so an open menu keeps following the refresh loop.
struct MenuBarMeterView: View {
    static let horizontalInset: CGFloat = 10
    static let width = MiniMeterCard.preferredWidth + horizontalInset * 2

    @Environment(DashboardModel.self) private var model
    let fallback: DeviceReading

    var body: some View {
        let reading = model.readings[fallback.id] ?? fallback
        MiniMeterCard(
            name: reading.device.name,
            statusText: reading.statusDetail,
            statusTone: TelemetryPalette.statusTone(
                for: reading.status,
                gpuStuck: reading.sample.gpuStuck == true
            ),
            sample: reading.sample,
            stale: reading.status != .online
        )
        .padding(.horizontal, Self.horizontalInset)
        .padding(.vertical, 3)
        .frame(width: Self.width)
    }
}
