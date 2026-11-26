# TelemetryDashboard

A read-only iOS/iPadOS/macOS telemetry dashboard. It shows the **Mac's own CPU
and memory** in the same frozen 480×480 panel layout used by the ESP32 board,
and can also discover **remote Spark hosts** on a trusted LAN via Bonjour and
display their `GET /stat?v=2` feed. Both sources appear in the dashboard,
WidgetKit widgets and App Intents.

macOS has no public system-wide API for GPU utilisation, SoC temperature or SoC
power draw, so those gauges render `--` for local data. Nothing is guessed or
fetched through a private API. Remote Spark hosts supply those fields normally.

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

## Build and test

```sh
swift build
swift test
xcodebuild -project TelemetryDashboard.xcodeproj -scheme TelemetryDashboardiOS \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
xcodebuild -project TelemetryDashboard.xcodeproj -scheme TelemetryDashboardMac \
  -sdk macosx -destination 'generic/platform=macOS' \
  CODE_SIGNING_ALLOWED=NO build
```

No flashing, serial access, Wi-Fi provisioning, or credential entry is part of
these gates. The Spark HTTP API is unauthenticated and read-only; local-network
discovery must be opt-in on the host and limited to a trusted LAN.

## Data contract

`stat <cpu> <gpu> <mem_used_mb> <mem_total_mb> <temp_c> <power_dw> <cores> <host> [<gpu_mhz> <gpu_stuck>]`

v1 has 9 tokens, v2 has 11. `-` means unknown and renders as `--`; missing
values are never coerced to zero. A sample younger than 5 s is ONLINE. See
Spark's `docs/PROTOCOL.md` for the authoritative grammar.
