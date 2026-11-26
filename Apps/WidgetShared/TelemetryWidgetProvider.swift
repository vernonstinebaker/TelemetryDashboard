import Foundation
import TelemetryDashboardKit
import WidgetKit

struct TelemetryWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

struct TelemetryWidgetProvider: TimelineProvider {
    let store: WidgetSnapshotStore

    init(store: WidgetSnapshotStore = WidgetSnapshotStore(
        directory: AppIdentity.directory() ?? FileManager.default.temporaryDirectory
    )) {
        self.store = store
    }

    func placeholder(in context: Context) -> TelemetryWidgetEntry {
        let sample = TelemetrySample()
        return TelemetryWidgetEntry(
            date: Date(),
            snapshot: WidgetSnapshot(
                writtenAt: Date(),
                deviceID: "placeholder",
                deviceName: "Telemetry",
                sample: sample,
                status: .waiting
            )
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (TelemetryWidgetEntry) -> Void) {
        completion(entry())
    }

    func getTimeline(
        in context: Context,
        completion: @escaping (Timeline<TelemetryWidgetEntry>) -> Void
    ) {
        let now = Date()
        let next = Calendar.current.date(byAdding: .minute, value: 15, to: now) ?? now
        completion(Timeline(entries: [entry(at: now)], policy: .after(next)))
    }

    private func entry(at date: Date = Date()) -> TelemetryWidgetEntry {
        TelemetryWidgetEntry(date: date, snapshot: store.load())
    }
}
