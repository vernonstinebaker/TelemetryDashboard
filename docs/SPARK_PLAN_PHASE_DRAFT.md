# Draft phase for Spark's `PLAN.md` — append after current work is green

**Do not apply this while Phase 6.4/6.5, Phase 7, or a release gate is in
flight.** Spark's `PLAN.md` is authoritative and is being edited there. This is
staged text only, kept in the Apple companion repository so the two work
streams do not collide.

Insert the following as **Phase 9** between the current Phase 8 and Section 5,
mark it `not_started`, and add one progress-log entry when it is applied.

---

### Phase 9 — Optional Apple companion client (host DNS-SD slice)

**Goal:** let an iOS/iPadOS/macOS client find a Spark host on a trusted LAN,
without turning the unauthenticated read-only API into an Internet-exposed
service. The Apple app itself lives in a separate repository on macOS at
`/Volumes/EnvoyUltra/Programming/Swift/TelemetryDashboard`; this phase covers only
the Rust host changes and contract needed by it.

- [ ] **9.1 Advertisement policy.** Add an explicit opt-in to advertise DNS-SD
      (e.g. `--discover`, or automatically only when `--bind` selects a
      non-loopback address). Loopback-only `run` must never advertise. Record
      the decision in `docs/COMPATIBILITY.md` as an extension, not upstream
      parity. Tests: `discovery_is_off_by_default`,
      `discovery_requires_lan_bind`, `discovery_does_not_change_stat_contract`.
- [ ] **9.2 Minimal DNS-SD responder.** After dependency/license/security
      review, add a bounded responder (for example `mdns-sd`, pinned in
      `Cargo.lock`) publishing `_sparkesp32._tcp.local.` with TXT records limited
      to `version`, `proto`, and a stable non-secret instance identifier. No
      Wi-Fi settings, hostname credentials, passwords, tokens, or shell/path
      data in TXT records. Bound record count and length; shut down cleanly on
      SIGINT/SIGTERM. Tests: `mdns_txt_is_bounded`, `mdns_has_no_secret_fields`,
      `mdns_stops_with_runtime`, `mdns_advertisement_uses_bound_port`.
- [ ] **9.3 Discoverability contract.** Document in `docs/PROTOCOL.md` the
      service type, TXT keys, the `/healthz` identity fields a client may use,
      and the fact that remote health is redacted. Do not add a new write route.
      Test: `discovery_doc_matches_implementation`.
- [ ] **9.4 Security review.** Confirm the API remains read-only and
      unauthenticated by design; advertisement is opt-in; LAN bind and firewall
      guidance are explicit; no new external helper process; no Python/Node;
      no credential in logs, health output, TXT records, or errors. Resolve all
      high findings before enabling the phase.
- [ ] **9.5 Canonical gates.** `cargo fmt --all -- --check`, host check/clippy
      `-D warnings`/test/doc with firmware excluded, portable C6 check, and the
      firmware target check/build if this phase touches the firmware graph.
      Never flash or open a serial port as part of these gates.

**Exit:** host gates green, security findings closed, docs match behavior, and
the Apple companion's parser tests pass against unchanged v1/v2 golden lines.
Do not claim that discovery works on a real LAN without an explicit, human-
authorized HIL session on an isolated test network.

---

### Parking-lot clarification to add in Section 9

Change the "alternative Zig or Swift ports" item to read: "alternative Zig or
Swift **firmware** ports" — Phase 9 is an Apple client consuming the HTTP API,
not a replacement for the C6 firmware.
