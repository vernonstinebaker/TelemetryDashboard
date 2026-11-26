import SwiftUI

@main
struct TelemetryDashboardMacApp: App {
    @State private var model = DashboardModel(sampler: HostStatisticsSampler())
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        MenuBarExtra {
            VStack(alignment: .leading, spacing: 6) {
                Text("CPU \(model.sample.cpu.map(String.init) ?? "--")%")
                Text("Memory \(model.sample.memUsedMB.map(String.init) ?? "--") MB")
                Divider()
                Button("Refresh") {
                    Task { await model.refresh() }
                }
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
            }
            .padding()
        } label: {
            Image(systemName: "gauge.medium")
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.start() }
        }

        WindowGroup {
            MacDashboardView()
                .environment(model)
                .task { model.start() }
        }
        .windowStyle(.automatic)
    }
}
