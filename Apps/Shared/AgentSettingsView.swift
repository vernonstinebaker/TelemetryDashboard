import SwiftUI
import TelemetryDashboardKit

/// Explicit endpoint configuration for agents that Bonjour cannot reach:
/// Tailscale MagicDNS names, routable IPs across VLANs, or a port forwarded on
/// a trusted network. Nothing here is a credential and nothing is uploaded.
public struct AgentSettingsView: View {
    @Environment(DashboardModel.self) private var model

    @State private var name = ""
    @State private var host = ""
    @State private var port = "5280"

    public init() {}

    public var body: some View {
        Form {
            Section("Add a remote agent") {
                TextField("Name", text: $name)
                TextField("Host or Tailscale name", text: $host)
                #if os(iOS)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                #endif
                TextField("Port", text: $port)
                Button("Add") {
                    guard let value = Int(port),
                          let device = DeviceDescriptor.configured(name: name, host: host, port: value)
                    else { return }
                    model.store.add(device)
                    model.store.select(id: device.id)
                    name = ""
                    host = ""
                }
                .disabled(name.isEmpty || host.isEmpty)
            }
            Section("Known agents") {
                ForEach(model.store.devices) { device in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(device.name)
                            Text(device.endpoint?.absoluteString ?? "No endpoint")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if device.id == AppIdentity.localMacID {
                            Text("Built-in")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            Button("Remove", role: .destructive) {
                                model.store.remove(id: device.id)
                            }
                        }
                    }
                }
            }
            Section {
                Text("Bonjour works on one local network. Across routers or Tailscale, add the agent by its Tailscale name or IP here.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
