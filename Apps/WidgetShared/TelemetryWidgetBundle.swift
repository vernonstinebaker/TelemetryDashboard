import SwiftUI
import WidgetKit

struct TelemetryWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: "TelemetryDashboardPanelWidget",
            provider: TelemetryWidgetProvider()
        ) { entry in
            TelemetryWidgetView(entry: entry)
        }
        .configurationDisplayName("Telemetry Panel")
        .description("A compact mirror of the local Mac or a discovered Spark host.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct TelemetryWidgetBundle: WidgetBundle {
    var body: some Widget {
        TelemetryWidget()
    }
}
