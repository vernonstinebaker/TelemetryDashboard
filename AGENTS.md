# AGENTS.md — TelemetryDashboard

Guidance for agents working in this repository. Read `PLAN.md` before changing
code; its **Resume here** block is the authoritative work state. This project
is a sibling of `../HealthData` and follows the fleet conventions in
`../AGENTS.md` (which takes precedence only where this file is silent).

## Purpose and boundaries

TelemetryDashboard is a read-only Apple dashboard for two kinds of telemetry:

1. **Local Mac metrics** — sampled by a standalone Swift `telemetry-agent`
   service (a launchd/systemd tool), never by the dashboard app.
2. **Remote hosts** — discovered via Bonjour on a trusted LAN, or configured
   explicitly in Settings for Tailscale MagicDNS / routable IPs, then fetched
   from `GET /stat?v=2` with the frozen compatibility rules.

The dashboard apps, widgets and App Intents are **views only**: they fetch and
render, never sample and never serve.

It never writes to a host or board, never provisions Wi-Fi, and handles no
credentials. Do not add a password field, keychain secret, or upload path.

- **Sensor sources:** GPU utilisation comes from IOAccelerator's
  `Device Utilization %`, SoC/PMU temperature from the AppleVendor HID sensors,
  per-core CPU from `host_processor_info`, and total system power from
  AppleSMC `PSTR` (`PDTR`/IOReport fallback). SMC reads work unprivileged for
  the unsandboxed agent; never guess or invent a value. The HID temperature
  path is a local-utility implementation; document it before App Store shipping.
- **Wire contract:** Spark's `docs/PROTOCOL.md` defines stat v1/v2, `-` unknowns,
  5 s stale threshold and 3 s USB/Wi-Fi handover. Never invent a metric or
  coerce a missing one to zero.
- **Three artifacts:** this app does not replace the Rust host or the C6
  firmware; it is an independent client.
- **No HealthData interference:** do not edit `../HealthData` as part of this
  project. In particular, HealthData deliberately avoids Bonjour and has a test
  asserting its sync code contains no `NWBrowser`; leave it alone.
## Layout

| Path | Responsibility |
|---|---|
| `Sources/TelemetryDashboardKit` | Foundation-only models, strict parser/encoder, freshness, snapshot DTOs, fetch protocol. No SwiftUI, AppKit/UIKit, HealthKit, or Network framework. |
| `Sources/TelemetryDashboardUI` | Shared SwiftUI panel, palette, rings, cards. No networking. |
| `Sources/TelemetryAgentCore` | Bounded HTTP server, macOS sampler, Bonjour publisher, CLI config. Network.framework and Darwin live here, not in the app. |
| `Sources/TelemetryAgent` | `telemetry-agent` executable entry point for launchd/systemd. |
| `packaging/` | Reviewed launchd plist and systemd unit examples; nothing is auto-installed. |
| `Apps/TelemetryDashboardiOS` | iPhone/iPad app: discovery, dashboard, device list, App Intents, widget snapshot writer. |
| `Apps/TelemetryDashboardMac` | macOS app: local Mac sampler, menu-bar status item, dashboard window. |
| `Apps/TelemetryDashboardWidgetsiOS`, `Apps/TelemetryDashboardWidgetsMac` | WidgetKit extensions sharing sources. |
| `Tests/`, `Apps/*Tests` | Swift Testing suites; fixtures live in `Fixtures/`. |
| `docs/` | Architecture, protocol mapping, discovery/security, Spark plan-phase draft. |

## Architecture rules

1. `TelemetryDashboardKit` imports Foundation only. Parsing, models, freshness,
   snapshot codecs and the `MacMetricsSampling` protocol live there so
   `swift test` runs on the Mac without a simulator. The Darwin/`host_statistics64`
   implementation, `NWBrowser` discovery, and UIKit/AppKit code live in app
   targets behind injectable protocols with fakes.
2. View models are `@MainActor @Observable final class` types, never
   `ObservableObject`. Swift 6 language mode and strict concurrency everywhere.
3. One primary type per file; the file name matches the type. Tests mirror the
   source path (`Sources/TelemetryDashboardKit/Foo.swift` ->
   `Tests/TelemetryDashboardKitTests/FooTests.swift`).
4. All DTOs crossing an App Group boundary are `Codable` and bounded. Missing
   metrics are `nil` and render as `--`.
5. No force-unwraps except on static test fixtures. No `print` of device data,
   URLs, or anything secret-like in production code.
6. User-facing strings are literal `LocalizedStringResource` or SwiftUI
   `Text` keys; do not build them from runtime `String` values.
7. Device identity is stable across launches: persist a service-derived UUID;
   never use a DHCP IP as `AppEntity.id` or as a saved-device key.

## Bonjour and network safety

- The Spark host must **opt in** to DNS-SD advertisement and only advertise
  when bound to a non-loopback address. The upstream API is unauthenticated and
  read-only; discovery must not turn it into an Internet-exposed service.
- Browse for a dedicated service type (`_sparkesp32._tcp`) and require
  `NSBonjourServices` plus `NSLocalNetworkUsageDescription` in both apps. Show a
  clear "local network only, telemetry is read-only" explanation.
- **Bonjour does not cross routers or Tailscale.** For wide-area clients, add
  the agent explicitly in Settings by Tailscale MagicDNS name or routable IP.
  Do not add a cloud relay, directory service or push dependency.
- Treat discovery results as untrusted input: validate service name, endpoint,
  TXT record lengths, duplicate/stale entries, and verify `/healthz` identity
  before displaying or saving a device. Only ever issue `GET /stat?v=2` and
  `GET /healthz` to a discovered endpoint.
- Never put credentials, Wi-Fi settings, provisioning commands, or shell/path
  data into a request, log, widget snapshot, or test fixture.

## App Intents and widgets

- `perform()` is not `@MainActor` and is retriable; make side effects idempotent
  and do irreversible work last. Return through `.result(...)` factories.
- Use `supportedModes` (`IntentModes`) rather than deprecated `openAppWhenRun`.
  Prefer `.background`; escalate with `.foreground(.dynamic)` only when needed.
- `AppEntity.id` is a public contract; never renumber or reuse it. Every
  `AppEnum` case needs a display representation. Register Sendable `@Dependency`
  values at `App.init()`.
- App Shortcut phrases must include `\(.applicationName)`, `shortTitle` and
  `systemImageName`. Don't in-app actions explicitly with
  `IntentDonationManager.shared.donate`.
- WidgetKit widgets never fetch. The app writes a snapshot to an App Group;
  `TimelineProvider`s read it and use `.after(next)` policies. Home-screen
  widgets are last-known-status; the macOS menu bar is the near-live surface.

## Skills

Load Apple-published skills from `~/.agents/skills` rather than relying on
training memory: `swiftui-specialist`, `swiftui-whats-new-27`,
`app-intents-specialist`, `app-intents-whats-new-27`, `modernize-tests`,
`device-interaction`, `llmchat-mac-settings-ui` (Mac settings/status), and
`audit-xcode-security-settings` for release hardening.

## Gates

From the repository root:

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

No hardware, flashing, serial access, Wi-Fi credentials, or network writes to
Spark are part of these gates. Xcode UI verification requires the
`device-interaction` procedure and a human-confirmed simulator/device.

## Git and file safety

Use `main` terminology. Do not commit, tag, push, reset, clean, or delete files
unless explicitly asked. Treat unfamiliar or pre-existing files as user work.
Never run a destructive command merely to make a build or test pass.

## Definition of done

A change is done when its focused Swift Testing cases and the gates above pass,
`PLAN.md` and docs match behavior, no secret or device-supplied control text is
logged, and any unverified UI/HIL claim is explicitly named as unverified.
