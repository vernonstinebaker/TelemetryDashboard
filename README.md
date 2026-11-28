# TelemetryDashboard

A read-only iOS/iPadOS/macOS telemetry dashboard. The apps are **views only**:
a lightweight Swift `telemetry-agent` samples the Mac's CPU/memory and serves
`GET /stat?v=2`; the dashboard discovers or is pointed at agents and renders the
frozen 480×480 panel, WidgetKit widgets and App Intents.

The agent reads GPU utilisation from IOAccelerator, SoC/PMU temperature from
the AppleVendor HID sensors, per-core CPU from `host_processor_info`, and total
system power from the AppleSMC `PSTR` key (`PDTR` DC-in fallback). SMC access
works unprivileged for this unsandboxed agent; IOReport component energy is only
a fallback. Remote Spark hosts supply their own total power and GPU-clock
fields normally.

## Discovery

On one trusted LAN, the agent publishes `_sparkesp32._tcp` over Bonjour and the
apps attach automatically. Bonjour does **not** cross routers or Tailscale, so
for wide-area use add the agent in Settings by its Tailscale MagicDNS name or
routable IP. There is no cloud relay or directory service.

Seeded sources are the local Mac agent (`127.0.0.1:5280`), the Rust Spark host
(`spark-f276:8787`), and a MacBook Air. Both Mac agents are installed as launchd
LaunchAgents; a MacBook Air is also discovered over Bonjour. Deleted devices
stay deleted (saved state is authoritative after the seed migration). On a Mac
whose provisioning profile lacks the App Group, device order and settings fall
back to the app's sandbox Application Support directory.

## Running the agent

```sh
swift build -c release
.build/release/telemetry-agent --port 5280 --bind 127.0.0.1
# on a trusted LAN only:
.build/release/telemetry-agent --port 5280 --bind 192.168.1.20 --advertise
```

Example service definitions are in `packaging/` (launchd plist and systemd
unit). They are reviewed artifacts, not auto-installed.

## Dashboard behavior

- One card per device, modeled on the physical panel.
- Memory reads `used/total GB`.
- Cards support drag-to-reorder (press-and-drag on macOS, press-and-hold then
  drag on iPhone/iPad); the order persists.
- Mac window size and position persist between launches.
- iPad uses a sidebar in regular width; iPhone remains single-column.

## Status

The Kit, shared panel, both apps, App Intents and widgets are implemented; see
`PLAN.md` for the authoritative state. This repository does **not** contain
Rust code and does not modify the Spark checkout or the HealthData app.

## Remote

Hosted privately on Gitea at `http://orangepi:3000/vds/TelemetryDashboard`,
clone URL `git@orangepi:vds/TelemetryDashboard.git`. An OpenCode automation
pushes `main` to `origin` every two hours; the agent also pushes after each
completed phase.

## Layout

- `Sources/TelemetryDashboardKit` — Foundation-only parser, models, freshness,
  snapshot codec and fetch protocol.
- `Sources/TelemetryDashboardUI` — shared SwiftUI panel and palette.
- `Apps/TelemetryDashboardiOS`, `Apps/TelemetryDashboardMac` — app targets.
- `Apps/TelemetryDashboardWidgetsiOS`, `Apps/TelemetryDashboardWidgetsMac` — widgets.
- `Fixtures/` — synthetic golden stat lines; no secrets or real hosts.
- `docs/SPARK_PLAN_PHASE_DRAFT.md` — staged Rust-side DNS-SD phase, to be
  appended to Spark's `PLAN.md` only after its current work is green.

## Deployment (2026-11-28)

| Platform | State |
|---|---|
| Mac mini (a Mac) | Signed Release app at `~/Applications/Telemetry.app`; release agent under launchd |
| MacBook Air (a MacBook Air) | Release agent under launchd |
| iPhone | Signed Release build installed, launched, and verified |
| iPad Pro | Signed Release build installed, launched, and verified |
| iPad mini | Signed Release build installed, launched, and verified |
| Spark (spark-f276) | Rust agent on 8787; shown as a source card |

Total Mac power is read unprivileged from AppleSMC `PSTR`/`PDTR`; the values shown
in the app are true system power, not IOReport estimates.

## Build and test

```sh
swift build
swift test
xcodebuild -project TelemetryDashboard.xcodeproj -scheme TelemetryDashboardiOS \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
xcodebuild -project TelemetryDashboard.xcodeproj -scheme TelemetryDashboardMac \
  -sdk macosx -destination 'generic/platform=macOS' \
  -allowProvisioningUpdates build
```

Signing follows the sibling apps (`DEVELOPMENT_TEAM=""`, Automatic,
`-allowProvisioningUpdates`). The Mac app uses an AppKit status-item delegate,
as HealthData does, for a reliable window.

No flashing, serial access, Wi-Fi provisioning, or credential entry is part of
these gates. The Spark HTTP API is unauthenticated and read-only; local-network
discovery must be opt-in on the host and limited to a trusted LAN.

## Data contract

`stat <cpu> <gpu> <mem_used_mb> <mem_total_mb> <temp_c> <power_dw> <cores> <host> [<gpu_mhz> <gpu_stuck>]`

v1 has 9 tokens, v2 has 11. `-` means unknown and renders as `--`; missing
values are never coerced to zero. A sample younger than 5 s is ONLINE. See
Spark's `docs/PROTOCOL.md` for the authoritative grammar.
