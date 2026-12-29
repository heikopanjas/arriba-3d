# Recent Updates & Decisions

This file is the append-only log of project decisions and notable changes, maintained by coding agents following the `recent-updates` skill. Everything below the marker line is user-owned history that slopctl never writes; `slopctl update` keeps the part above the marker current while it is unedited.

<!-- {changelog} -->

### 2026-12-29 (v0.6.2, 01:33:11 CET, verify the signed release candidate)

- disabled base entitlement injection for the Release app after finding debugger access in the signed bundle
- added automatic signature, profile, entitlement and version checks to the Release build
- included the release verifier in the coverage digest and repeated the gate on both production targets
- verified a clean Debug build and both test suites without a team or provisioning profile
- rationale: catch signing regressions before hardware validation while keeping local development independent of distribution credentials
- version bump: 0.6.1 to 0.6.2 (PATCH for Release signing and verification, build 7)

### 2026-12-29 (v0.6.1, 01:25:39 CET, verify recovery and monitor latency)

- tested held-button removal, repeated USB attachment, hidden input, sleep, wake and idle relaunch
- added opt-in callback timing and queue measurements with a visible countdown for continuous input
- tested cleanup after offline and invalid-argument close results observed on physical removal
- compared idle and hidden runs in Instruments and reviewed the read-only HID paths
- rationale: verify responsiveness and resource cleanup without adding input recording to the app
- version bump: 0.6.0 to 0.6.1 (PATCH for diagnostics, regression tests and internal source organization, build 6)

### 2026-12-29 (v0.6.0, 01:06:35 CET, visualize the Compact in 3D)

- added an absolute six-axis pose, a fixed base and a marked cap projected with Core Graphics
- added a keyboard toggle, Reduce Motion support, cached rendering and a numeric fallback
- verified the accessibility values for all six axes, buttons, status and report rate
- fixed the stale menu status and brought the monitor forward when the app is inactive
- rationale: compare physical motion to raw readings while keeping the monitor usable without graphics
- version bump: 0.5.0 to 0.6.0 (MINOR for 3D visualization, build 5)

### 2026-12-29 (v0.5.0, 00:51:16 CET, display live SpaceMouse readings)

- added Show Monitor with six centered bars, signed counts, button states and measured reports per second
- reused one window and sampled complete snapshots only while visible and connected
- tested range limits, simulated reports during occlusion, reopening and immediate clearing on disconnect
- rationale: show the latest input without replaying old motion or driving rendering from every USB report
- version bump: 0.4.0 to 0.5.0 (MINOR for the numeric monitor, build 4)

### 2026-12-29 (v0.4.0, 00:41:34 CET, read the USB SpaceMouse Compact)

- added a single session owner, bounded report queue, monotonic rate counter and nonexclusive IOKit discovery
- verified USB framing, all six axis signs, button positions and reconnect behavior on the Compact
- wired menu status, Reconnect and the supplied PDF templates to the session lifecycle
- added hardware-independent lifecycle and callback tests, a separate diagnostic and branch checks for throwing reads
- rationale: handle removal and stale input safely before presenting raw values and keep future transports independent
- version bump: 0.3.0 to 0.4.0 (MINOR for live USB input, build 3)

### 2026-12-29 (v0.3.0, 00:19:13 CET, decode Compact input reports)

- added the connection contracts, Compact device definition and stateful six-axis and button decoder
- tested interleaved reports, signed extremes, invalid lengths, padding and independent sessions
- reconciled LLVM coverage with compiler file lists and syntax checks for declaration-only files
- rationale: verify raw device behavior before live integration and distinguish empty declarations from missing executable coverage
- version bump: 0.2.0 to 0.3.0 (MINOR for Compact decoding, build 2)

### 2026-12-29 (v0.2.0, 00:15:06 CET, track slopctl files)

- added the installed project skills and their slopctl tracker to version control
- rationale: keep the repository's coding instructions and installation metadata together across checkouts
- version unchanged: project guidance only

### 2026-12-29 (v0.2.0, 00:12:07 CET, establish the menu bar shell and coverage gate)

- added the XcodeGen app, shared core framework, hosted and hostless tests, local builds and release signing
- added an isolated SwiftSyntax branch pass alongside native LLVM coverage and verified that an omitted switch case fails the gate
- rationale: establish a testable shell and reliable coverage evidence before integrating device input
- version bump: 0.1.0 to 0.2.0 (MINOR for the first runnable shell and build commands, build 1)

### 2026-12-29 (v0.1.0, 00:02:08 CET, require full automated coverage)

- made 100% line, function, region and branch coverage separate completion requirements for every milestone and the product
- added R21 and planned instrumentation checks in P1 after the local Swift probe emitted no branch records
- rationale: detect coverage gaps early and prevent missing data from being counted as a pass
- version unchanged: requirements and implementation plan only

### 2026-12-28 (v0.1.0, 23:58:01 CET, specify the live monitor and plan implementation)

- defined the Compact monitor requirements, report examples and scope of later features in `Docs/Software Specification.md`
- linked eight phases to automated checks and four guided hardware checks in `Docs/Implementation Plan.md`
- rationale: split work into independently verifiable tasks and distinguish simulated results from device evidence
- version unchanged: planning documents only

### 2026-12-28 (v0.1.0, 23:51:28 CET, record macOS signing details)

- documented the app bundle ID and Developer ID distribution settings from the supplied provisioning profile
- rationale: match the registered app identity while keeping development and tests independent of release signing
- version unchanged: project guidance only

### 2026-12-28 (v0.1.0, 23:47:03 CET, design SpaceMouse connections and select XcodeGen)

- separated discovery, connection handling, report decoding and session state in the monitor design
- defined how to reset input on disconnect and ignore callbacks after a connection switch
- selected XcodeGen with `project.yml` as the build specification
- rationale: keep the monitor independent of connection method and make Xcode projects reproducible
- version unchanged: design only

### 2026-12-28 (v0.1.0, 23:41:00 CET, omit the copyright year)

- removed the year from the copyright notice in `LICENSE` at the author's request
- version unchanged: notice only

### 2026-12-28 (v0.1.0, 23:40 CET, adopt the MIT license)

- added the MIT license to the repository root and linked it from `AGENTS.md`
- rationale: make the project's reuse and distribution terms explicit
- version unchanged: licensing and documentation only

### 2026-12-28 (v0.1.0, define Arriba3D scope and development practices)

- documented the SwiftUI menu bar app and direct IOKit HID input for the SpaceMouse Compact
- made the six-axis and two-button monitor the first milestone, with per-app controls and MIDI planned later
- defined review, testing and documentation practices for device input and mapped actions
- rationale: verify hardware behavior before generating events and keep automated tests independent of the device
- version unchanged: documentation only

### 2025-10-05 (v0.1.0, initial setup)

- initial AGENTS.md setup
- established core coding standards and conventions
- defined repository structure and governance principles
