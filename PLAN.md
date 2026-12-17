# TelemetryDashboard — Active TDD Plan

This file is the single source of truth for implementation. Read `AGENTS.md`
first. Do not start work from chat history or treat an unchecked task as done.

## Resume here — read this first

| Field | Value |
|---|---|
| Status | `in_progress` |
| Active phase | Phase 4 — release docs and remaining verification |
| Last completed task | 2L.5 agent leak and overhead fix (uncommitted, not deployed): HID CoreFoundation leaks released, host name resolved once, 0.75 s shared sample cache, connection deadline/cap. Before that: 3.7 Mac menu-bar mini-meters |
| WIP notes | macOS-only staging project at `~/Programming/Swift/TelemetryDashboard`. Spark's Rust work is in flight; its authoritative `PLAN.md` is deliberately untouched. `docs/SPARK_PLAN_PHASE_DRAFT.md` contains the exact text to append to Spark once Phase 6.4/6.5/7 is green and tested. The 3.7 mini-meters are committed (`5011bde`) and released as `2026.12.17 (2026121701, 5011bde)` on both Macs; iPhone/iPad installs are pending because the devices were locked. |
| Files currently dirty | 2L.5 (awaiting owner review): `Sources/TelemetryAgentCore/{MacSensorReader,AgentSampler,AgentServer,IOReportPowerReader,SMCPowerReader}.swift`, new `AgentHostName.swift`/`SampleCache.swift`, `Sources/TelemetryAgent/main.swift`, four new test files in `Tests/TelemetryAgentCoreTests`, `README.md`, this file. `~/bin/telemetry-agent` and the launchd agents still run the leaking build until redeployed. |
| Last verification | 2026-12-17 (2L.5): `swift test` green (66 tests); `swift build -c release --product telemetry-agent` succeeds; spare-port soak of the release agent shows no heap growth (see progress log). Earlier 2026-12-17 release: `swift test` green (52 tests); signed Release Mac and iOS builds succeed; Mac apps on example-mac and example-air replaced at `~/Applications/Telemetry.app`, seal verified, relaunched and running. iOS devices locked at install time. Earlier: 2026-12-17 (3.7): `swift build` and `swift test` green (52 tests); Mac and iOS `xcodebuild` gates succeed with `CODE_SIGNING_ALLOWED=NO`; mini-meter layout checked by offscreen render only, live drop-down unverified. Earlier: `swift test` green (47 tests); signed Release Mac/iOS builds succeed; iPhone, iPad Pro, and iPad mini Release builds installed, launched, and verified with screenshots; Mac app installed at `~/Applications/Telemetry.app`; both Mac agents run release binaries under launchd. example-air (2026-12-04): signed Release app installed — `codesign --verify --deep --strict` passes, executable md5 identical to example-mac's; `devices.json` mirrors example-mac (loopback agent, `example-mac.local:5280`, `example-spark.local:8787`; `.local` names because Tailscale is stopped on the Air) and persists across relaunch; live sockets show the app polling all three endpoints; agent binary md5 matches the release build and power measured 4.0 W idle → 10.2 W under brief CPU load → 4.0 W, so the low idle reading is genuine. Visual UI on the Air is **unverified**: `screencapture` over SSH is denied by Screen Recording permission. |
| Blockers | Spark-side DNS-SD is still staged only. Physical HIL for the reference board remains with the Spark project. |

**Status values:** `not_started` · `in_progress` · `blocked` · `phase_complete` · `done`.

## 1. Strategy

### Decision

Build one Swift package (`TelemetryDashboardKit`, `TelemetryDashboardUI`) plus separate
iPhone/iPad, Mac, and two WidgetKit extension targets in a JSON-format Xcode
project, following `../HealthData`. Swift 6 strict concurrency, iOS/macOS 27,
Swift Testing. The SwiftUI panel is a faithful re-creation of the frozen
`crates/ui/src/layout.rs` constants from Spark; it is **not** the LVGL renderer
and cannot claim pixel identity.

Telemetry has two sources. A standalone Swift `telemetry-agent` samples the
Mac's CPU and memory via public Darwin APIs and serves the frozen stat v2 wire
format; GPU utilisation and temperature are live, and total system power comes
from AppleSMC `PSTR` (IOReport fallback). The dashboard is view-only. Remote sources are Spark hosts
discovered on a trusted LAN, or configured explicitly for Tailscale/WAN, and
read from `GET /stat?v=2`. APIs are unauthenticated and read-only, so discovery
is opt-in and LAN-only. No Wi-Fi credentials, provisioning, OTA, touch, or board
writes are in scope.

### Explicitly out of scope

- Changing the Rust host or firmware as part of this repository; the Spark
  DNS-SD advertisement is staged in `docs/SPARK_PLAN_PHASE_DRAFT.md` only.
- Editing `../HealthData`, including its deliberate no-Bonjour test.
- Live Activities, Siri phrases that mutate device state, push notifications,
  iCloud sync, analytics, or any third-party upload.
- Pixel-identical LVGL output, Android, watchOS, tvOS, visionOS.

## 2. Wire contract (frozen from Spark)

`stat <cpu> <gpu> <mem_used_mb> <mem_total_mb> <temp_c> <power_dw> <cores> <host> [<gpu_mhz> <gpu_stuck>]`

- v1: 9 tokens; v2: 11 tokens. `-` means unknown; never coerce to zero.
- Percent 0–100, memory 0–2,147,483,647 MB, temperature -50–150 °C, power
  0–100,000 deciwatts, up to 32 cores, host 1–63 safe ASCII chars, GPU MHz
  0–10,000, stuck flag 0/1/`-`. Line limit 256 bytes including newline.
- A sample at age `<5000 ms` is ONLINE; at `>=5000 ms` it is stale. USB feed
  suppresses Wi-Fi while younger than 3000 ms.
- `GET /healthz` is available for identity validation, but remote responses are
  deliberately redacted; never depend on its display details.

## 3. Mandatory TDD loop

For every behavior or bug fix:

1. Add the named Swift Testing case or fixture first.
2. Run only that test and confirm it fails for the intended reason.
3. Implement the smallest change that makes it pass.
4. Re-run the focused test, then the affected package suite.
5. Run `swift build`, `swift test`, and the two `xcodebuild` gates.
6. Update the task checkbox, **Resume here**, and the append-only progress log.

Tests use fakes and `Fixtures/` golden lines. No test uses a real board, a real
Wi-Fi password, a production host, a fixed port, or a live GPU.

## 4. Phases and tasks

### Phase 0 — Scaffolding and authoritative docs

- [x] **0.1 Repository skeleton.** `AGENTS.md`, this `PLAN.md`, `README.md`,
      `Package.swift`, `docs/`, `Fixtures/`, app/extension directories.
- [x] **0.2 Spark phase draft.** `docs/SPARK_PLAN_PHASE_DRAFT.md` records the
      Rust-side DNS-SD phase to append after Spark's current work is green.
- [x] **0.3 Xcode JSON project.** Generate with `swiftpm2xcproj`, add iOS/Mac
      app and two widget targets, bundle IDs, Info.plist keys, entitlements,
      deployment targets and schemes. Verify both `xcodebuild` gates.

### Phase 1 — Foundation Kit

- [x] **1.1 Bounded sample model.** `TelemetrySample` with optional metrics, at
      most 32 cores, source, receive time. Tests: `sample_keeps_missing_metrics_nil`,
      `sample_caps_cores_at_32`.
- [x] **1.2 Strict stat parser.** Allocation-light v1/v2 tokenizer with all or
      nothing commit. Tests: `parser_accepts_golden_v1`,
      `parser_accepts_golden_v2`, `parser_rejects_wrong_token_count`,
      `parser_rejects_out_of_range`, `parser_rejects_oversized_line`,
      `parser_rejects_bad_core_list`, `parser_rejects_non_ascii_host`,
      `parser_keeps_unknowns_nil`.
- [x] **1.3 Freshness and status.** Testable clock injection; 5 s ONLINE
      boundary and stale rendering verdict. Tests: `fresh_at_exactly_5000ms`,
      `stale_after_5000ms`, `unknown_age_is_not_online`.
- [x] **1.4 Snapshot codec.** Bounded `Codable` App Group snapshot with fake
      directory. Tests: `snapshot_round_trip`, `snapshot_rejects_truncated_json`,
      `snapshot_preserves_nil_metrics`.
- [x] **1.5 Fetch protocol and fake.** `SparkFetching` with URLSession
      implementation and an in-memory fake; no discovery in the Kit.
      Tests: `fetcher_parses_v2_body`, `fetcher_rejects_non_200`,
      `fetcher_rejects_oversized_body`.

**Exit:** `swift build`/`swift test` green; no Network/SwiftUI import in Kit.

### Phase 2 — Shared SwiftUI panel

- [x] **2.1 Palette and geometry.** Frozen colours and 480×480 coordinates from
      Spark. Tests: `palette_matches_c6_constants`,
      `ring_geometry_matches_c6_constants`.
- [x] **2.2 Panel view.** Three rings, core cells, two tiles, title/status/
      reason, `--` for missing, grey stale rings, amber clock-stuck, degree and
      one-decimal watt formatting. Tests: `panel_formats_power`,
      `panel_formats_temperature`, `panel_renders_missing_as_dash`,
      `panel_heat_boundaries`.
- [x] **2.3 Widget family variants.** Compact panel for small/medium system
      families. Tests: `compact_panel_uses_same_snapshot`.

**Exit:** UI package tests green; no networking in `TelemetryDashboardUI`.

### Phase 2L — Standalone Swift telemetry agent

- [x] **2L.1 Agent service.** `TelemetryAgentCore` provides a bounded HTTP/1.1
      server (`GET`/`HEAD` only, one request per connection, 2048-byte request
      line) for `/stat?v=2`, `/stat` and `/healthz`, with no-store responses.
      Tests: `parsesStatV2AndHealth`, `protocolVersionUsesLastV`,
      `rejectsBadRequests`, `emitsV1AndV2Lines`, `healthNeverCarriesSecrets`.
- [x] **2L.2 Sampler and publisher.** `MacSystemSampler` uses Darwin CPU/VM
      counters, IOAccelerator GPU utilisation, AppleVendor HID temperature, and
      IOReport power rails. `AgentDiscovery` publishes `_sparkesp32._tcp` with
      bounded TXT records (including `kind=mac`).
      Tests: `mac_cpu_delta_matches_known_ticks`, `mac_memory_never_underflows`,
      `mac_gpu_temperature_power_are_unavailable`.
- [x] **2L.3 CLI and service artifacts.** Strict bounded flags (`--port`,
      `--bind`, `--name`, `--advertise`, `--id`), stable instance ID, SIGINT/
      SIGTERM shutdown, reviewed launchd plist and systemd unit. Tests:
      `defaultsAreLoopbackAndSilent`, `explicitLanBindEnablesAdvertisement`,
      `rejectsInvalidInput`. No installer is executed.
- [x] **2L.4 View-only dashboard.** The apps no longer sample; the Mac app has
      no sampler. Settings allow explicit remote endpoints for Tailscale/WAN,
      where Bonjour cannot reach. Cards show memory as `used/total GB`, persist
      drag order, and the Mac window restores its frame. iPads use an adaptive
      sidebar in regular width; iPhones stay single-column.
- [x] **2L.5 Long-running agent hygiene.** Every HID `Copy` result is released
      (the agent had reached a ~76 GB footprint after ~7 days); the host name is
      resolved once from `LocalHostName` instead of `Host.current()` per sample;
      `SampleCache` shares one real sample for 0.75 s across `/stat` and
      `/healthz`; connections are owned by the server, closed after 5 s idle and
      capped at 32. Tests: `AgentHostNameTests`, `SampleCacheTests`,
      `repeatedSamplingStaysSaneAndDoesNotLeak` (malloc-growth check that fails
      on the pre-fix reader), `servesRequestsAndReleasesEveryConnection`,
      `idleConnectionIsClosedAtDeadline`.

**Exit:** Mac target sampler tests green; IOReport/HID paths documented; no guessed metric.

### Phase 3 — Apps, discovery, App Intents, widgets

- [x] **3.1 Discoverer.** `NetServiceBrowser` for `_sparkesp32._tcp` behind a protocol,
      Info.plist local-network keys, stubbed fake browser. Tests:
      `discoverer_ignores_duplicate_endpoints`,
      `discoverer_rejects_oversized_txt`,
      `discoverer_survives_network_change`.
- [x] **3.2 Device store and identity.** Stable persisted UUID, endpoint
      validation and `/healthz` identity check. Tests:
      `device_id_is_stable`, `device_rejects_unexpected_service_type`.
- [x] **3.3 iPhone/iPad dashboard.** Fetch, poll, write widget snapshot, device
      list. Tests: `dashboard_uses_fake_fetcher`,
      `dashboard_writes_snapshot_after_fetch`.
- [x] **3.4 Mac menu bar.** Near-live refresh loop and window reuse from
      HealthData's pattern; switch between local Mac sample and selected remote
      Spark host. Tests: `menu_model_refreshes_local_mac`,
      `menu_model_refreshes_with_fake_fetcher`.
- [x] **3.5 App Intents.** Device entity/query, refresh and status intents,
      shortcuts provider with stable phrases. Tests: `intent_returns_result`,
      `device_entity_id_is_stable`, `shortcut_phrase_contains_app_name`.
- [x] **3.6 Widgets.** App Group snapshot providers and widget bundle for both
      platforms. Tests: `provider_reads_shared_snapshot`,
      `provider_uses_expired_policy`.
- [x] **3.7 Menu-bar mini-meters.** The status-item drop-down shows one
      micro-sized device card per host (max 8, the refresh limit) above Open
      Dashboard / Refresh / Quit, live while open. Shared `MiniMeterCard`,
      `CoreHeatStrip`, `DeviceStatusBadge`, `PanelFormatting.memoryPercent`/
      `devicePower` and `TelemetryPalette.statusTone` replace duplicated card
      code. Tests: `memoryPercentKeepsMissingNil`,
      `devicePowerHidesZeroAndMissing`, `statusToneFollowsLinkStatus`,
      `miniMeterFitsMenuBarBudget`, `miniMeterKeepsHeightWhenMetricsAreMissing`.
      Live menu rendering on a running app is **unverified**.

**Exit:** both `xcodebuild` gates green; no device/HIL claim.

### Phase 4 — Verification and handoff

- [ ] **4.1 Security review.** No secrets, no writes, validated device strings,
      entitlements scoped, local-network copy reviewed.
- [ ] **4.2 Documentation.** README quick start, compatibility/gaps, discovery
      security, and explicit note that Spark-side advertisement is not in this
      repository.
- [ ] **4.3 UI verification.** Simulator/device checks only with the
      `device-interaction` procedure; otherwise mark unverified.

## 5. Progress log (append-only)

### 2026-11-26 — Scaffolding

- Created this repository beside `../HealthData` on this Mac. Added `AGENTS.md`,
  `PLAN.md`, directory layout and `docs/SPARK_PLAN_PHASE_DRAFT.md`.
- Confirmed Xcode 27.3 / Swift 6.4.4, `xcodeproj`/`xcprojformatter` and
  `swiftpm2xcproj` availability; no files were changed in Spark or HealthData.
- Renamed the project from SparkDashboard to TelemetryDashboard after the user
  clarified that the Mac itself is also a monitored source (CPU/memory local,
  GPU/temperature/power honestly `--`); the two-source scope is now recorded in
  `AGENTS.md` and the Phase 2L plan.
- No code or tests have been run yet.

### 2026-11-26 — Kit, panel, apps, discovery, intents and widgets

- Renamed the project to TelemetryDashboard and added the two-source scope:
  local Mac CPU/memory via public Darwin APIs, plus remote Spark hosts.
- TDD green: 26 Kit tests (strict v1/v2 parser, freshness, snapshot codec,
  response validation, Mac CPU/memory arithmetic) and 8 UI tests (palette,
  frozen geometry, formatting, heat boundaries). `swift test` passes.
- Generated the JSON Xcode project with `swiftpm2xcproj`, then added four
  targets with `xcodeproj`: iPhone/iPad app, Mac app, and iOS/macOS widget
  extensions, all sharing the Kit/UI frameworks and an App Group.
- Implemented `NetServiceBrowser` discovery of `_sparkesp32._tcp` with bounded
  TXT/endpoint validation, stable service-name device IDs, a dashboard model
  with 1 s refresh and snapshot writing, App Intents (`RefreshTelemetryIntent`,
  stable `TelemetryDeviceEntity`, `AppShortcutsProvider` phrase), and a
  WidgetKit timeline provider/view for both platforms.
- Both `xcodebuild` target builds succeed with signing disabled. Simulator UI,
  real Bonjour HIL and device App Group behaviour remain unverified.
- Created the private Gitea repository `yourname/TelemetryDashboard` on
  `git.example:3000` with `tea`, added `origin`, and pushed the first commit.
  Registered a two-hourly OpenCode automation that pushes `main` to `origin`.

### 2026-11-26 — Standalone agent and visual polish

- Built `TelemetryAgentCore` (bounded HTTP server, stat encoder, Darwin sampler,
  Bonjour publisher, strict CLI) and the `telemetry-agent` executable.
  `swift test` is green with 46 tests; a loopback curl smoke test returned valid
  `/stat?v=2` and `/healthz` responses.
- Converted the iPhone/iPad and Mac apps to pure views: removed the in-app
  sampler, added `AgentSettingsView` for explicit Tailscale/WAN endpoints.
- Added the reviewed launchd plist and systemd unit under `packaging/`.
- Polished the panel with gradient rings, status pill, glass cards and a gauge
  App Icon (1024 PNG + generated `.icns`).
- Reworked the Mac dashboard after review: smaller window like HealthData,
  adaptive palette and card surfaces, CPU history card, and a `DevicePanelCard`
  that mirrors the physical display (title/status, three rings with sub-values,
  CPU-core heat strip, two green device-temp/power tiles).
- Switched the Mac app to HealthData's AppKit `NSApplicationDelegate` + status
  item pattern so the window and menu-bar item are reliable outside Xcode.
- Configured signing like the sibling apps (`DEVELOPMENT_TEAM=""`,
  Automatic, `-allowProvisioningUpdates`); the local Debug Mac build is now
  properly signed and builds successfully.
- Reworked the dashboard into a per-device card grid (one card per agent,
  each mirroring the physical panel) with a 90° arc gap at the bottom, softer
  green accents, adaptive dark surfaces and a darker settings sheet.
- The agent now reports GPU utilisation (IOAccelerator), SoC/PMU temperature
  (AppleVendor HID sensors) and per-core CPU (`host_processor_info`). Package
  power remains `--` because it needs a privileged SMC helper; this is
  documented rather than guessed.
- Removed the duplicated Settings toolbar button, left-aligned the sidebar
  actions, and deduplicated devices by host label (configured carrier wins over
  Bonjour). Device deletions now persist: saved state is authoritative after a
  one-time seed migration.
- Seeded the Rust Spark agent (`example-spark:8787`) so its full stat line,
  including GPU clock and power draw, appears as a card.
- Deployed `telemetry-agent` to example-air as a launchd LaunchAgent; it
  serves on `0.0.0.0:5280`, advertises `_sparkesp32._tcp`, and is discovered by
  the dashboard. Verified with curl and `dns-sd`.
- Corrected the local agent's source label to `local` rather than `via Wi-Fi`.
- Mac power remains `--` on macOS because package power needs a privileged
  SMC helper; Spark's card shows real power (e.g. 86.7 W).

### 2026-11-27 — Cross-device polish and persistence

- iOS app rebuilt with the corrected framework rpath and widget `NSExtension`;
  installed and verified on iPhone, iPad Pro, and iPad mini. iPad Pro/mini use
  an adaptive `NavigationSplitView` sidebar in regular width.
- Device cards support SDK 27 drag-to-reorder; the order persists via
  `DeviceStore.reorder`.
- Mac window size/position persist through `NSWindow` frame autosave.
- Memory sub-labels render as `used/total GB`; zero-effective power is shown as
  `--` instead of a false `0.0 W`.
- Both Mac agents run under launchd. example-air was redeployed and advertises
  over Bonjour again. This Mac persists devices in its sandbox Application
  Support because the current provisioning profile lacks the App Group.
- Spark is seeded (`example-spark:8787`) and supplies true total power.
- Correction: SMC reads work unprivileged once the struct uses native-endian
  fields. `PSTR` gives true total system power on both the M4 Pro mini and M2
  Air (Air: ~0.5 W idle, ~10.5 W under load); IOReport is fallback only.

### 2026-11-28 — Release builds

- Built `telemetry-agent` in release mode and deployed it to both Macs
  (`~/bin/telemetry-agent`, launchd `com.plus.agility.telemetry-agent`).
- Replaced the Debug Mac app with a signed Release build at
  `~/Applications/Telemetry.app` and installed signed Release iOS builds on
  iPhone, iPad Pro, and iPad mini.
- iPhone, iPad Pro, and iPad mini Release builds installed, launched, and
  verified with screenshots after unlocking.
- Source remains clean and pushed; binaries are deployment artifacts and are
  not committed.

### 2026-12-04 — Release app and current agent on example-air

- Installed the signed Release `Telemetry.app` at `~/Applications` on
  example-air. The first `scp -r` copy dereferenced the framework symlinks
  ("bundle format is ambiguous"), so the bundle was re-copied with
  `rsync -a --delete`; `codesign --verify --deep --strict` then passes and the
  executable md5 matches example-mac's build.
- Wrote a mirrored `devices.json` on the Air (seeded state had dropped the
  `example-air` entry as this machine itself and kept only loopback plus a
  bare `example-spark` name that does not resolve there): loopback agent,
  `example-mac.local:5280`, `example-spark.local:8787`, local agent selected — same
  three sources as example-mac, with `.local` names because Tailscale is stopped
  on the Air. The config persists across an app relaunch.
- Redeployed the release `telemetry-agent` (md5 `c0ae0bec…`, byte-identical to
  example-mac's build) and kickstarted
  `com.plus.agility.telemetry-agent`; `/stat?v=2` responds.
- Verified the Air app fetches all three endpoints by observing live and
  TIME_WAIT sockets: loopback `127.0.0.1:5280` at ~1/s, `192.0.2.6:5280`
  (example-mac), and `192.0.2.87:8787` (spark).
- Power check on the Air: ~4.0 W idle, 10.2 W under a brief CPU load, back to
  ~4.0 W — the low idle draw is genuine sensor behaviour, not a stale agent.
- Visual UI verification on the Air remains unverified: `screencapture` over
  SSH is denied by Screen Recording permission.

### 2026-12-17 — Menu-bar mini-meters (3.7)

- The Mac status-item menu now starts with one `MiniMeterCard` per device:
  host name and connection badge, 44 pt CPU/GPU/MEM rings, TEMP/POWER
  readouts and a 7 pt per-core heat strip on the dark card surface. Ring
  sub-labels (GPU MHz, used/total GB), the CPU CORES caption and the readout
  tiles are dropped. Missing metrics stay `--`; stale hosts render grey.
- Each meter is an `NSMenuItem` whose view is an `NSHostingView` reading the
  live `DashboardModel`; the delegate rebuilds the meters in
  `menuNeedsUpdate(_:)`, so device changes appear on the next open. The
  existing Open Dashboard, Refresh (⌘R) and Quit (⌘Q) items are unchanged.
- `DeviceCard` now uses the extracted `CoreHeatStrip`, `DeviceStatusBadge`,
  `TelemetryPalette.deviceCardGradient`, `PanelFormatting.memoryPercent` and
  `devicePower`; `DeviceRing` gained a `lineWidth` parameter (default 7, so
  dashboard rendering is unchanged). Both apps use `TelemetryPalette.statusTone`.
- `swift build` and `swift test` green (52 tests); Mac and iOS `xcodebuild`
  gates succeed with signing disabled. The card was rendered offscreen with
  `ImageRenderer` for a layout check; the live drop-down on a running app is
  unverified because the installed app was deliberately not replaced or
  relaunched.

### 2026-12-17 — Release of 3.7 menu-bar mini-meters

- Owner approved release. Committed 3.7 as `5011bde` and pushed to Gitea `origin`.
- Version stamped per the fleet convention: `CFBundleShortVersionString`
  `2026.12.17`, `CFBundleVersion` `2026121701` in all four `Info.plist` files.
  `GitCommit` `5011bde` is written into the built bundles after the build and the
  bundles are re-signed with the same Apple Development identity; the seal passes
  `codesign --verify --deep --strict`. There is no `Inject Git Version` build phase
  yet, and the apps do not display the version.
- Signed Release `Telemetry.app` installed with `ditto`/`rsync -a` at
  `~/Applications/Telemetry.app` on example-mac and example-air and relaunched;
  both are running. Previous bundles were backed up beside them.
- iPhone, iPad Pro and iPad mini: signed Release build ready, but
  `devicectl` reported all three devices locked, so they still run the previous
  build. Install once they are unlocked.
- The live menu-bar drop-down has not been visually verified.
- `telemetry-agent` was not touched.

### 2026-12-17 — telemetry-agent leak and overhead fix (2L.5)

- Diagnosis: the launchd agent on example-mac reached a ~76 GB footprint after
  ~7 days with 75–87 threads at ~8.5% CPU.
- Leaks fixed: `temperatureCelsius()` never released
  `IOHIDEventSystemClientCopyServices`, `IOHIDServiceClientCopyProperty` (×~230
  per read) or `IOHIDServiceClientCopyEvent` results (~1,500 blocks / ~89 KB per
  sample); the IOReport subscription was never released; `gpuUtilization()`
  leaked the next registry object when it returned early; `mach_host_self()`
  added a port reference four times per sample; an idle client connection was
  held forever. HID function pointers now return `Unmanaged` and every +1 result
  is taken with `takeRetainedValue()`.
- Overhead: `Host.current().name` (a blocking reverse lookup, 0.1–5 s) is
  replaced by `<lowercased LocalHostName>.local`, byte-identical to before
  (`example-mac.local`). `gethostname()` is not used directly because Tailscale
  sets it to the MagicDNS name (`example-mac.<tailnet>.ts.net`). HID reads use a short-lived client with
  AppleVendor temperature matching (70 services instead of 232); the ~66
  per-sensor `CopyEvent` calls (~0.1 s) remain the floor. IOReport is created
  only if SMC fails; SMC key info is cached. Connections run on one serial
  queue instead of the global queue.
- Spare-port soak (release builds, port 5298 old vs 5299 new, 300 polls 0.8 s
  apart, then 300 requests from 4 parallel clients): old reached 924k malloc
  nodes / 66 MB footprint / 85 threads, burst latency 665 ms; new stayed at
  1.2–1.7k nodes / 5 threads during spaced polls, burst latency 3.5 ms, and
  returned to 1,151 nodes and 2 threads 45 s after the burst (Network.framework
  holds closed-connection path objects for ~40 s). CPU time over the spaced
  phase: 15.2 s old vs 1.8 s new.
- Not deployed: `~/bin/telemetry-agent` and the launchd services on both Macs
  were not touched.
