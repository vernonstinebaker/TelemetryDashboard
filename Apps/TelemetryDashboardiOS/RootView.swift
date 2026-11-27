import SwiftUI
import TelemetryDashboardUI

struct RootView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var showingSettings = false

    var body: some View {
        Group {
            if sizeClass == .regular {
                NavigationSplitView {
                    IOSSourceSidebar(onSettings: { showingSettings = true })
                } detail: {
                    DashboardCardsView(
                        showsSettingsButton: false,
                        onSettings: { showingSettings = true }
                    )
                }
                .navigationSplitViewStyle(.balanced)
            } else {
                NavigationStack {
                    DashboardCardsView(
                        showsSettingsButton: true,
                        onSettings: { showingSettings = true }
                    )
                }
            }
        }
        .sheet(isPresented: $showingSettings) {
            NavigationStack {
                AgentSettingsView()
                    .navigationTitle("Settings")
                    .toolbar {
                        Button("Done") { showingSettings = false }
                    }
            }
        }
        .preferredColorScheme(.dark)
    }
}
