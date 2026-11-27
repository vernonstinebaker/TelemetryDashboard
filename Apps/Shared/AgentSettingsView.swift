import SwiftUI
import TelemetryDashboardKit
import TelemetryDashboardUI

/// Explicit endpoint configuration for agents Bonjour cannot reach:
/// Tailscale MagicDNS names, routable IPs across VLANs, or a trusted port
/// forward. Nothing here is a credential and nothing is uploaded.
public struct AgentSettingsView: View {
    @Environment(DashboardModel.self) private var model

    @State private var name = ""
    @State private var host = ""
    @State private var port = "5280"

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                section("ADD A REMOTE AGENT") {
                    VStack(spacing: 10) {
                        field("Name", text: $name, prompt: "a MacBook Air")
                        field("Host or Tailscale name", text: $host, prompt: "a MacBook Air")
                        field("Port", text: $port, prompt: "5280")
                        Button {
                            guard let value = Int(port),
                                  let device = DeviceDescriptor.configured(name: name, host: host, port: value)
                            else { return }
                            model.store.add(device)
                            model.store.select(id: device.id)
                            name = ""
                            host = ""
                        } label: {
                            Label("Add agent", systemImage: "plus.circle.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(TelemetryPalette.green)
                        .disabled(name.isEmpty || host.isEmpty)
                    }
                    .telemetryCard()
                }

                section("KNOWN AGENTS") {
                    VStack(spacing: 0) {
                        ForEach(model.store.devices) { device in
                            HStack(spacing: 10) {
                                Image(systemName: device.source == .localMac ? "desktopcomputer" : "display")
                                    .foregroundStyle(
                                        device.id == model.store.selectedID
                                            ? TelemetryPalette.green
                                            : TelemetryPalette.muted
                                    )
                                    .frame(width: 20)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(device.name)
                                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                                        .foregroundStyle(TelemetryPalette.ink)
                                    Text(device.endpoint?.absoluteString ?? "Built-in placeholder")
                                        .font(.system(size: 10, weight: .medium, design: .rounded))
                                        .foregroundStyle(TelemetryPalette.muted)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                                if device.id == AppIdentity.localMacID {
                                    Text("BUILT-IN")
                                        .font(.system(size: 9, weight: .bold, design: .rounded))
                                        .foregroundStyle(TelemetryPalette.muted)
                                } else {
                                    Button("Remove", role: .destructive) {
                                        model.store.remove(id: device.id)
                                    }
                                    .buttonStyle(.borderless)
                                    .font(.system(size: 11, weight: .medium))
                                }
                            }
                            .padding(.vertical, 9)
                            if device.id != model.store.devices.last?.id {
                                Divider().opacity(0.5)
                            }
                        }
                    }
                    .telemetryCard()
                }

                Text("Bonjour works on one local network. Across routers or Tailscale, add the agent by its tailnet name or IP here.")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(TelemetryPalette.muted)
            }
            .padding(18)
        }
        .background(TelemetryPalette.background)
        .preferredColorScheme(.dark)
    }

    private func section<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(TelemetryPalette.muted)
            content()
        }
    }

    private func field(_ title: String, text: Binding<String>, prompt: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(TelemetryPalette.muted)
            TextField(prompt, text: text)
                .textFieldStyle(.plain)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(TelemetryPalette.raisedCard)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .stroke(TelemetryPalette.edge.opacity(0.1), lineWidth: 0.5)
                )
        }
    }
}
