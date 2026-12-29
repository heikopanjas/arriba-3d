# Arriba3D implementation plan

**Goal** · 0.2.0 read-only SpaceMouse Compact monitor · **Starting point** · 0.1.0 repository guidance · **Date** · 2026-12-29

[Software specification](Software%20Specification.md) · [Coverage gate](#automated-coverage-gate) · [Hardware checks](#hardware-checks) · [Requirements](#requirement-coverage) · [Later milestones](#later-milestones)

**P1–P8 complete.** The signed local candidate is 0.6.2 build 7.
All R01–R21 passed. See the [P8 results](#p8-results) for the artifact,
coverage counts and physical Release check. The [later milestones](#later-milestones)
remain open.

| Phase | Result | Depends on | Physical input |
| --- | --- | --- | --- |
| P1 | Reproducible XcodeGen project and verified coverage gate | Existing guidance | None |
| P2 | Compact report decoder | P1 | None |
| P3 | Connection and session lifecycle | P2 | Simulated |
| P4 | Live IOKit input and verified device definition | P3 | H1 |
| P5 | Menu bar and numeric monitor | P3 for simulation, P4 for live use | H2.1–H2.2 |
| P6 | 3D cap and accessible presentation | P5, H1 orientation | H2.1–H2.2 |
| P7 | Recovery and performance checks | P4–P6 | H2.3 and H3 |
| P8 | Signed local release candidate | P7 | H4 |

## Automated coverage gate

**R21 applies to every milestone and the finished product.** Run the gate
during development and again on the exact candidate. Keep the milestone open
until all four metrics separately reach 100% and the tests pass.

1. Inventory all first-party production targets and sources from the build.
   Include app, framework, UI, platform adapters and any production paths
   compiled only in a particular configuration. Keep a separate list of test
   code and dependencies. Reconcile this inventory with the instrumented build.
2. Run the automated suites with fresh profiles. Collect matching binaries,
   source revision or content digest, build settings and toolchain versions.
   Include the app target in coverage. Hostless core tests alone cannot cover it.
3. Use `xcrun llvm-profdata` and `xcrun llvm-cov export` for line, function
   and region counts. Validate branch records with a known control fixture.
   If native branch data is incomplete, use a verified automated source
   instrumenter that enumerates decisions and counts each outcome. Require a
   mapping to the original source. Never infer branches from line or region hits.
4. Compare integer counts by target and metric. Fail on any missed item, failed
   suite, missing source, stale profile, unavailable measurement or unexplained
   zero denominator. Reject a rounded 100%. For genuinely branch-free files,
   verify the absence of decisions against the source inventory.
5. Report uncovered locations and outcomes. Add tests or simplify the code,
   then rerun. Keep the four covered/total pairs, toolchain and report location
   alongside the candidate's results. Invalidate evidence after source changes.

**Toolchain check, 2026-12-29.** A temporary Swift 6.2.4 probe with an explicit
`if/else` produced 12/12 lines, 3/3 functions and 7/7 regions in Apple LLVM 17.
It emitted zero branch records with either one or both outcomes exercised.
That report fails R21. The [coverage runner](../Tools/Coverage/run.py) now
uses the [branch visitor](../Tools/Coverage/BranchVisitor.swift) for a second,
instrumented run.

## P1 · Establish the build

- [x] **P1.1** Create the root `project.yml` for macOS 15+, Swift 6 with strict
  concurrency, and a shared `Arriba3D` scheme. Set the app bundle ID to
  `com.panjas.arriba3d`. Track marketing and build versions in this manifest.
  Keep the roadmap target separate from the current built version.
- [x] **P1.2** Define an `ArribaCore` framework, an `Arriba3D` app embedding it
  and a hostless `ArribaCoreTests` target under `Tests/ArribaCoreTests/`.
  Add app-hosted tests for the app target and wire both suites into the
  scheme's Test action with coverage enabled. Add a minimal menu bar
  shell and a Swift Testing smoke test that exercises the module boundary.
- [x] **P1.3** Add `.gitignore` rules for generated projects, build products,
  user data, local signing files and result bundles. Keep `project.yml`, shared
  sources and test fixtures tracked. Make Debug independent of Developer ID.
- [x] **P1.4** Add `build.sh` with documented Debug build, test and Release modes
  that regenerate the project, propagate failures and isolate build output.
  Add prerequisites and commands to `README.md`. Follow the repository's
  Swift, build, version and updates skills as implementation proceeds.
- [x] **P1.5** Qualify the coverage tools with small Swift fixtures. Run
  partial and complete cases for `if` with and without `else`, `guard`,
  `switch`, loops, ternaries, optional fallback and short-circuit conditions.
  Include a missed outcome on an otherwise executed line. Verify the expected
  outcomes and counts. Resolve the branch instrumentation gap before accepting
  the gate. Keep any source instrumentation confined to a test build.
- [x] **P1.6** Implement `./build.sh coverage` using the procedure above.
  Test a passing fixture and failures for each individual metric, absent
  branch records, a missing app target, an outdated profile and a percentage
  that rounds to 100%. Return a nonzero exit status on failure.

**Exit check.** Generate the project twice from the same manifest. A clean
Debug build and hostless test pass with no controller or distribution profile.
The menu bar shell launches and quits. Generated files stay out of Git.
Coverage controls distinguish partial from complete runs for all four metrics.

**P1 verification · 2026-12-29 · build 1.** The project and scheme were
identical across two generations. Debug launched and quit as an accessory.
Both test targets and strict formatting passed. The local Release signature
verified and the embedded profile matched the installed copy. No device input
was used. The live monitor milestone remained open after P1.

| Target | Lines | Functions | Regions | Branches |
| --- | --- | --- | --- | --- |
| Arriba3D | 18/18 | 5/5 | 5/5 | No decisions in the three shell files |
| ArribaCore | 8/8 | 1/1 | 4/4 | 2/2 |

The coverage run with source digest prefix `81345c43a072` recorded 17/30
and 30/30 fixture outcomes. All eight gate checks passed. A separate negative
run omitting the connected-state test reported 1/2 branches, identified the
missed case and exited with an error. Re-run `./build.sh coverage` after edits.

Use the following commands after P1.2 to check the underlying build independently
of the wrapper. Run from the repository root.

```sh
xcodegen generate
xcodebuild -project Arriba3D.xcodeproj -scheme Arriba3D \
  -configuration Debug -destination 'platform=macOS' build
xcodebuild -project Arriba3D.xcodeproj -scheme Arriba3D \
  -configuration Debug -destination 'platform=macOS' test
```

## P2 · Prove decoding without a device

- [x] **P2.1** Turn the [worked example](Software%20Specification.md#worked-decoder-example)
  into a parameterized Swift test plus a sequential replay test. Assert every
  intermediate state and the accepted count. Add failing cases before decoder code.
- [x] **P2.2** Put the [shared contracts](../AGENTS.md#spacemouse-connection-design)
  in `ArribaCore/`, one primary type per file. Define Compact matching, axis
  ranges and button metadata in `CompactDeviceDefinition.swift`. Leave physical
  button names unassigned until H1.
- [x] **P2.3** Implement `CompactReportDecoder.swift`. Validate length before
  reading bytes, decode signed little-endian pairs without alignment assumptions,
  widen to the state type and replace only the reported group. Return no
  snapshot for an invalid report. Mask off button padding.
- [x] **P2.4** Cover zero, ±1, ±350, signed 16-bit extremes, all four button
  combinations, padding, identical repeats, unknown IDs, empty, short and
  oversized payloads. Include a payload whose first byte equals its ID.
  Test separate decoder instances and interleaved axis and button reports.

**Exit check.** The fixture produces five accepted reports and all six
expected results, including an unchanged state on rejection. No
IOKit, SwiftUI, device access or wall-clock delays are needed for these tests.

**P2 verification · 2026-12-29 · 0.3.0 build 2.** All nine hostless tests
passed. The [replay tests](../Tests/ArribaCoreTests/CompactReportDecoderTests.swift)
checked all six snapshots and accepted five reports. A separate optimized
check exercised all 65,536 bit patterns for each axis group and for the
two-byte button payload. P4 records the subsequent live verification.

| Target | Lines | Functions | Regions | Branches |
| --- | --- | --- | --- | --- |
| Arriba3D | 18/18 | 5/5 | 5/5 | No decisions in the shell |
| ArribaCore | 43/43 | 9/9 | 18/18 | 6/6 |

Coverage digest prefix `3fc084383d94`. All 11 production files were compiled.
Four files declared only types and protocol requirements. The gate checked
their syntax and confirmed zero decisions. All nine gate checks passed.

## P3 · Own one connection at a time

- [x] **P3.1** Create test doubles for discovery, `SpaceMouseConnection` and
  a controllable monotonic clock. Let tests pause an open or read, inject
  reports and failures and observe close counts. Replay the same fixtures
  with cable, receiver and Bluetooth metadata.
- [x] **P3.2** Write lifecycle tests for all [connection states](Software%20Specification.md#connection-states).
  Cover two candidates, delayed open, removal during a read, reopening the
  same model, late updates and failures from the old session, and cancellation
  with no more reports. Synchronize on events instead of sleeping.
- [x] **P3.3** Implement `SpaceMouseSession.swift` with one serialized owner,
  generation checks, a session-local decoder and one reader. Invalidate before
  awaiting cleanup. Cancel and close on all exit paths, including stale opens.
  Publish neutral state immediately on loss.
- [x] **P3.4** Implement a bounded, ordered input queue. On overflow invalidate
  the session, report the failure and allow recovery. Test a stalled consumer
  and a burst ending in button release. Keep UI coalescing downstream of decoding.
- [x] **P3.5** Implement accepted-report counting with the injected clock.
  Test idle intervals, repeats, invalid reports, delayed sampling and session
  resets. Store only the latest complete snapshot for presentation.

**Exit check.** Every simulated transport gives identical raw states. After a
switch, finishing or failing the old read cannot alter the new state. Repeated
close is safe, suspended readers finish and no test depends on physical input.

**P3 verification · 2026-12-29 · 0.4.0 build 3.**
[SessionTests.swift](../Tests/ArribaCoreTests/SessionTests.swift) replayed
the same input over all three simulated methods. Tests covered removal
before open, late open and read results, repeated close, read cancellation,
overflow and recovery. Five valid reports over two simulated seconds produced
2.5 reports/s. Invalid input did not count. Reset cleared both state and rate.
See the combined P3/P4 coverage below.

## P4 · Connect the USB Compact

- [x] **P4.1** In `ArribaCore/HID/`, implement `HIDDiscovery.swift` with
  IOKit matching for the device definition, initial enumeration and arrival
  and removal events. Deduplicate matches. Test selection with unrelated
  devices, two candidates and a receiver without an available controller.
- [x] **P4.2** Implement `HIDConnection.swift`. Keep registration, storage and
  teardown on the owning execution context. Open without exclusive access.
  Retain callback storage until callbacks have ceased, copy reports before
  returning and ensure close resumes any pending read exactly once.
  Inject system calls so tests exercise the production callback, ownership
  and error paths even when no device is connected.
- [x] **P4.3** Add a Debug-only, opt-in diagnostic view or test harness that
  shows timestamp, reported ID, byte count, payload and decoded fields for
  the selected device. Limit capture duration and keep data in memory. Test
  denied, busy, unsupported and removed cases via injected errors.
- [x] **P4.4** Run [H1](#h1--identify-reports-and-controls) with the user.
  Compare actual callback bytes against the descriptor. Verify whether the
  ID is present in the buffer for each report type. Normalize at the adapter
  boundary. Resolve any discrepancy with a failing fixture before changing code.
- [x] **P4.5** Add minimal sanitized examples of verified input to the suite.
  Record device, connection mode, direction signs and button numbering.
  Keep serial numbers, local paths and raw diagnostic dumps out of fixtures.

**Exit check.** Connecting before and after launch works without 3DxWare.
Each physical control produces the expected report and the recorded samples
replay identically. Record any actual system prompt and its effect. If H1 must
wait, continue P5 with simulated input and leave hardware support unverified.

**P4 verification · 2026-12-29 · 0.4.0 build 3.** H1 passed on a USB Compact
with macOS 15.8.6. See the [hardware record](#h1-results). The production
discovery check opened the connected controller, cleared the session on
removal and reopened it automatically on attachment. A final startup and
stop check reported USB, then returned to waiting. Debug launched as an
accessory and quit. Both supplied template images loaded at 18 × 18 points.
The Release bundle passed strict signature verification. H4 followed in P8.

All 31 automated tests passed with no skips. Xcode 26.3, Swift 6.2.4 and
XcodeGen 2.49.1 produced the local report
`.build/Coverage/81c30449bbde-ti1szwhp/summary.json`.
All nine gate checks passed. The partial control hit 18/32 outcomes and
the full control hit 32/32, including normal and throwing reads.

| Target | Lines | Functions | Regions | Branches |
| --- | --- | --- | --- | --- |
| Arriba3D | 54/54 | 15/15 | 19/19 | 4/4 |
| ArribaCore | 405/405 | 73/73 | 179/179 | 103/103 |

## P5 · Deliver the numeric monitor

- [x] **P5.1** Test presentation with injected snapshots in `MonitorPresentationTests.swift`.
  Cover state labels, raw signs, scale saturation, neutral clearing, button
  combinations, hidden views and the latest snapshot on reopen. Keep the
  testable calculations in `ArribaCore`, independent of a running app.
- [x] **P5.2** Implement a main-actor `MonitorModel.swift` in the app with
  one subscription. Publish motion at most 60 times a second when visible.
  Update connection status separately. Stop refresh work while hidden.
- [x] **P5.3** Wire `Arriba3DApp.swift` to a SwiftUI `MenuBarExtra`, a single
  monitor window and Quit. Start discovery once, focus the existing window
  on repeated opens and tear down the session on termination.
- [x] **P5.4** Implement `MonitorView.swift` and reusable `AxisRow.swift`.
  Show status and recovery actions, grouped raw counts and bars, two text
  button states, device name, method and measured report rate. Use fixed-width
  digits to avoid layout jumps. Verify waiting and error layouts with fixtures.

**Exit check.** Compare live output to H1. Closing and reopening the window
neither restarts discovery nor replays a backlog. Verify the numeric portion
of H2 now or together with the 3D view after P6.

**P5 verification · 2026-12-29 · 0.5.0 build 4.** All 39 tests passed
without skips. [MonitorPresentationTests.swift](../Tests/ArribaCoreTests/MonitorPresentationTests.swift)
checks the signed bounds, scale, button combinations and neutral state.
[MonitorTests.swift](../Tests/Arriba3DTests/MonitorTests.swift) covers
window reuse, suspended sampling, partial release while hidden and immediate
reopening on the latest sample. At 1,000 simulated ticks per second, the
model published at most 60 motion updates and skipped unchanged snapshots.
Debug launched and quit as a menu bar app. Release passed signature checks.

The USB check used the Debug framework and the production monitor window on
macOS 15.8.6. Both signs appeared on each axis, with readings within H1's
descriptor range. The monitor displayed all four button combinations. Its
peak measured input rate was about 125 reports/s. The temporary check needed
a separate quit after its timer stopped. The final neutral sample was not
recorded. Repeat directional and release checks alongside the 3D view in H2.

| Target | Lines | Functions | Regions | Branches |
| --- | --- | --- | --- | --- |
| Arriba3D | 360/360 | 53/53 | 77/77 | 30/30 |
| ArribaCore | 424/424 | 77/77 | 189/189 | 109/109 |

Xcode 26.3, Swift 6.2.4 and XcodeGen 2.49.1 produced
`.build/Coverage/f14b66a93bb7-b9r2oaal/summary.json`. All nine gate checks
passed. The branch controls measured 18/32 and 32/32 outcomes.

## P6 · Add the 3D cap

- [x] **P6.1** Test a pure pose calculation using neutral, single-axis,
  combined, held and out-of-range snapshots. Use the orientation from H1.
  Decide and record the transform order, maximum travel and rotation.
- [x] **P6.2** Build `CapView.swift` with original geometry for the base, cap
  and orientation mark. Use a native Apple rendering API. Keep the camera and
  base fixed. Derive each pose from the latest complete state and suspend
  rendering when hidden, idle or disabled.
- [x] **P6.3** Add the 3D visibility control and Reduce Motion behavior.
  Exercise the fallback without a renderer. Validate keyboard access, VoiceOver
  labels, contrast, light and dark modes and the smallest supported window.
  Drive the actual views in automated tests with injected device states,
  accessibility settings and renderer success and failure.
- [x] **P6.4** Run [H2.1–H2.2](#h2--validate-the-monitor). Compare the physical cap,
  signed readout and 3D pose. Correct visual coordinate conversion without
  changing the decoder's raw signed values.

**Exit check.** Holding the same input produces the same pose indefinitely.
After a return to zero the cap is centered. The monitor remains fully usable
with graphics disabled.

**P6 verification · 2026-12-29 · 0.6.0 build 5.** The
[pose tests](../Tests/ArribaCoreTests/CapPoseTests.swift) cover H1 signs,
clamping, combined transforms, 500 repetitions of a held sample and neutral
reset. See [cap geometry and motion](Software%20Specification.md#cap-geometry-and-motion)
for the transform order and limits. [Hosted tests](../Tests/Arriba3DTests/CapViewTests.swift)
verify pixel-identical reset, reuse while stationary, scale changes, an
unavailable bitmap context, both motion preferences and ⌘3. The in-process
accessibility tree exposed the status, six signed readings, both button
states and rate as text. Light and dark renders were inspected. The 480-point
layout handled a wrapping error and both actions. A local keyboard check
resized the same window from 480 to 748 points and back.

The first live run exposed a stale menu and a window ordered behind the
active app. The menu and icon now observe the session directly. The monitor
moves to the current Space and explicitly comes forward. A disposable Debug
build on macOS 15.8.6 confirmed that invoking **Show Monitor** from the real
status menu brought up a visible connected window. After stopping discovery
in that instance, **Reconnect** went from enabled while waiting to disabled
with the USB Compact connected. The standard Debug app was relaunched.
The operator confirmed on 2026-12-29 that the app, numeric monitor and 3D
view worked flawlessly with the USB Compact after the fixes. This is the
operator’s overall acceptance of P6. The individual H2.1–H2.2 gestures were
not logged separately. H2.3 performance measurements remain scheduled for P7.

All 46 tests passed without skips. The signed Release bundle passed strict
signature verification. Xcode 26.3, Swift 6.2.4 and XcodeGen 2.49.1 produced
`.build/Coverage/8c885177b9c4-f42e_8b2/summary.json`. All nine gate checks
passed. The branch controls measured 18/32 and 32/32 outcomes.

| Target | Lines | Functions | Regions | Branches |
| --- | --- | --- | --- | --- |
| Arriba3D | 564/564 | 80/80 | 119/119 | 54/54 |
| ArribaCore | 441/441 | 80/80 | 192/192 | 109/109 |

## P7 · Verify recovery and responsiveness

- [x] **P7.1** Run [H3](#h3--interrupt-and-recover). Exercise sleep, wake,
  reader cancellation and rapid reattachment. Add a regression test for
  every observed lifecycle fault.
- [x] **P7.2** Instrument callback arrival and main-actor publication with
  the same monotonic clock and session and sequence IDs. For each rendered
  update use the time of its newest contributing report. Record sample count,
  p95, accepted reports, rejected reports, overflows and display updates.
  Track queue depth separately so coalescing cannot hide a growing backlog.
- [x] **P7.3** Run [H2.3](#h2--validate-the-monitor) with the 3D view
  visible. Verify R15 and R16. Compare idle and hidden runs in Instruments.
  Inspect retained handles, tasks and buffers after ten simulated reconnects
  and the physical cycles in H3. Investigate sustained growth or idle redraws.
- [x] **P7.4** Review the HID and permission paths against R17. Confirm no
  control writes, unsolicited input sharing, saved captures or generated
  actions. Run `./build.sh coverage` and lint Swift sources with the checked-in
  `.swift-format`. Resolve failures before the release build.

**Exit check.** The recovery matrix passes. No reports overflow during normal
use, p95 meets the target and hiding the window stops motion-driven drawing.
Record the measured numbers and test environment.

### P7 results

2026-12-29 · 0.6.1 build 6 · USB SpaceMouse Compact · arm64 MacBook Pro ·
macOS 15.8.6 · Xcode 26.3 · Swift 6.2.4 · XcodeGen 2.49.1. The
[opt-in monitor](../Tests/Hardware/monitor.sh) uses the Debug framework
and the production delegate, window, presentation and rendering sources.
It runs separately from the menu bar app.

**H3 passed.** The monitor launched waiting, opened the first attachment and
cleared a held button, axes and report rate on unplug. Five physical removals
and reattachments produced one active registration at most. The third
connection was hidden after input. The next connection reopened with the
latest sample. Sleep closed session 6 cleanly. Wake opened session 7 and
accepted fresh input. Idle quit and a separate relaunch both closed cleanly.

Four physical removals returned `kIOReturnOffline` from the close call.
One returned `kIOReturnBadArgument`. These results occurred after unplug.
[RecoveryTests.swift](../Tests/ArribaCoreTests/RecoveryTests.swift) repeats ten
cycles for each of those results and for success. Each reader finished, its
callback and context cleared, and its owning connection was released.
[WakeTests.swift](../Tests/Arriba3DTests/WakeTests.swift) verifies a fresh
endpoint and first report after wake. A separate local ownership check
reopened the attached USB endpoint ten times with ten successful closes.
Weak references to the queues and connections cleared after each reader
finished. No duplicate readers or retained callback buffers were observed.

**H2.3 passed.** The first attempt included a 13.28-second input gap and was
discarded. A title-bar countdown guided the repeat. With the 3D window
visible for 30 seconds, the longest interval without a report was 0.503 s.

| Measurement | Result |
| --- | --- |
| Accepted / rejected / overflows | 3,495 / 0 / 0 |
| Outstanding reports, peak / end | 4 / 0 |
| Display publications / motion samples | 1,031 / 1,030 |
| Unmatched samples | 0 |
| Peak motion publications in any rolling second | 44 of 60 allowed |
| Callback to main-actor publication, nearest-rank p95 | 7.71 ms of 50 ms allowed |

[InputTap.swift](../Tests/Hardware/Monitor/InputTap.swift) timestamps arrival
before forwarding the callback. [ReportMetrics.swift](../Tests/Hardware/Monitor/ReportMetrics.swift)
matches each update to the newest contributing report using the open
generation and accepted count. It measures system uptime through main-actor
frame publication. This excludes display scanout. A publication with no new
report contributes no latency sample. Outstanding input includes buffered
reports and any handoff still awaiting acceptance. The peak bounds queue
depth independently of UI coalescing.

**Idle and hidden.** Instruments 26.0 Time Profiler with Allocations recorded
two 15-second quiet checks using a locally debug-signed test executable.
Both had zero reports and zero frame publications. In seconds 3–16 of each
trace, the profiler sampled 140 ms of CPU time visible and 40 ms hidden,
including the check itself. Neither trace sampled cap rendering in that
interval. The visible run sampled the monitor timer and the hidden run did
not. Local traces are in `.build/P7-traces.2ezUEC/`.

**Safety and coverage.** Reviewed the selected-device registry match, open
options, callback registration, cleanup and application actions. Production
code opens without seizing, reads only the selected Compact and contains no
output or feature writes, event synthesis, MIDI, networking, persistent
captures or Accessibility permission requests. The measurement harness is
excluded from the app. All 50 tests passed without skips. Strict Swift lint,
nine gate checks and both branch controls (18/32 partial, 32/32 full) passed.
Local evidence is in `.build/Coverage/c64ba3294f9b-x4ke6908/summary.json`.

| Target | Lines | Functions | Regions | Branches |
| --- | --- | --- | --- | --- |
| Arriba3D | 564/564 | 80/80 | 119/119 | 54/54 |
| ArribaCore | 441/441 | 80/80 | 192/192 | 109/109 |

## P8 · Build and verify the release candidate

- [x] **P8.1** Configure Release signing on the app target in `project.yml`.
  Use Developer ID Application, team `8J2G689FCZ` and profile specifier
  `Arriba 3D macOS`. Enable hardened runtime. Keep signing assets local.
  Confirm Debug and hostless tests still run without the distribution profile.
- [x] **P8.2** Regenerate, run the four-metric gate and build Release from
  a clean output directory. Attach the exact counts to the candidate record.
  Check version, build number, bundle ID, embedded framework and permitted
  entitlements. Verify with `codesign --verify --deep --strict --verbose=2`
  against the built app. Compare the embedded profile's application identifier
  with the signed app. Never store private keys or profile contents in the repo.
- [x] **P8.3** Run [H4](#h4--release-smoke-test) on the actual Release bundle.
  Record the build and results. Reopen any failed item and repeat the affected
  checks against the replacement build.
- [x] **P8.4** Complete the coverage table, README setup and troubleshooting,
  tested hardware list, known limitations, version and `UPDATES.md`. Review
  the final diff and identify the local artifact. Keep external notarization,
  packaging and publication as separate distribution work.

**Exit check.** All R01–R21 have passing evidence on the candidate or its
unchanged source, H4 passes on the signed app and limitations are documented.
Do not count a signed build as evidence of public distribution readiness.

### P8 results

2026-12-29 · 0.6.2 build 7 · USB SpaceMouse Compact · arm64 MacBook Pro ·
macOS 15.8.6 · Xcode 26.3 · Swift 6.2.4 · XcodeGen 2.49.1.

**Build and signing.** Regenerated with XcodeGen. A clean Debug build used
ad hoc signing with no team or embedded profile. Both suites passed with
50 tests and no skips. The first Release check found
`com.apple.security.get-task-allow` on 0.6.1 despite a valid signature.
The [verifier](../Tools/Release/verify.py) rejected that build. Disabling
base entitlement injection on the Release app removed debugger access.

Built `.build/Products/Release/Arriba3D.app` in clean Release directories.
The arm64 app and embedded ArribaCore passed strict signature verification
with Developer ID Application and hardened runtime. The app ID and team
matched the unexpired embedded profile for `com.panjas.arriba3d`. These
were the only signed app entitlements. The framework had none. The bundle
version and menu bar activation policy matched `project.yml`.
The local candidate's CDHash is `41c214347854c72d3f31830418e776bb30e67cf2`.
Packaging, notarization and publication remain outside P8.

**Coverage.** Strict Swift lint and nine gate checks passed. The partial
and full branch controls observed 18/32 and 32/32 outcomes respectively.
Both targets matched the current source digest in
`.build/Coverage/7b816b292df7-alksi_v5/summary.json`.

| Target | Lines | Functions | Regions | Branches |
| --- | --- | --- | --- | --- |
| Arriba3D | 564/564 | 80/80 | 119/119 | 54/54 |
| ArribaCore | 441/441 | 80/80 | 192/192 | 109/109 |
| Total | 1,005/1,005 | 160/160 | 311/311 | 163/163 |

**H4 passed.** Debug quit before the signed Release app launched with
the USB Compact attached. The operator confirmed all six axes, both buttons,
3D display, closing and reopening the monitor, recovery after one unplug
and reconnect, and normal typing and scrolling in another app throughout.
The Release window was visible. USB removal at 01:34:43 CET, reattachment
at 01:34:47 and process exit at 01:34:57 were independently observed.
The app, framework and test sources were unchanged from P7 (`7cd0ce2`).

## Hardware checks

The implementer starts the diagnostic view or app, confirms it is ready, then
asks the operator for **one action at a time**. Pause between actions and
confirm the observed result before continuing. Use gentle movements. Full
scale is unnecessary. The operator does not need to collect logs or use Terminal.

### H1 · Identify reports and controls

| Step | Operator action | Implementer records |
| --- | --- | --- |
| H1.1 | Leave the cap untouched for five seconds. | Baseline, silence or periodic reports, actual callback framing and idle offsets. |
| H1.2 | Slide left, release, slide right, release. Repeat forward and back, then lift and press down. | Dominant translation field, sign, range observed and return behavior for each pair. |
| H1.3 | Tilt forward and back, tilt sideways in both directions, then twist clockwise and counterclockwise. Release between movements. | Dominant rotational field and sign from the operator's viewpoint. Record any coupled axes. |
| H1.4 | Press left, release, press right, release. Hold both, release left first, then right. | Button bits, payload length, padding, simultaneous and partial releases. |
| H1.5 | Hold a gentle translation, add twist, press one button and release everything. | Independent updates survive interleaving. No stale fields remain after the device reports neutral. |

If a control appears reversed, first compare the callback bytes with the
decoded counts. If the device stops reporting before neutral, preserve the
evidence and investigate. Do not mask the behavior with a guessed timeout.

#### H1 results

2026-12-29 · 0.4.0 build 3 · macOS 15.8.6 · SpaceMouse Compact over USB.
The [standalone diagnostic](../Tests/Hardware/main.swift) observed the
expected ID prefix and length on all three input reports. Opening the
device succeeded without a reported prompt or permission change.

| Check | Result | Observation |
| --- | --- | --- |
| H1.1 | Pass | No reports in five seconds at rest. IDs 1 and 2 had seven bytes each and ID 3 had three, including the prefix. |
| H1.2 | Pass | X left −332, right +268. Y away −283, toward +278. Z lift −334, down +350. |
| H1.3 | Pass | Rx forward −346, back +135. Ry left +350, right −350. Rz clockwise from above +302, counterclockwise −313. |
| H1.4 | Pass | Left used bit 0, right bit 1. Both → right only → neither gave masks 3 → 2 → 0. Padding was zero. |
| H1.5 | Pass | Left remained pressed during combined translation and twist. Release returned all fields to neutral. |

The counts are samples, not calibration limits. Some gestures moved several
axes. [ObservedCompactTests.swift](../Tests/ArribaCoreTests/ObservedCompactTests.swift)
replays selected frames and checks field preservation and partial releases.
The operator also saw cursor movement. Neither reader generates pointer
events. The cause remains unverified. Check pointer behavior with Arriba3D
closed and open during the later interaction checks.

### H2 · Validate the monitor

- **H2.1** Repeat H1.2–H1.5 with the numeric and 3D displays visible. Confirm direction,
   button labels and that each indicator returns to its observed rest state.
- **H2.2** Hold a steady tilt for five seconds. Check for pose drift. Hide the 3D
   view, then close and reopen the window while holding a different pose.
- **H2.3** When prompted, move the cap continuously and gently for 30 seconds for P7.3.
   The implementer starts and stops the measurement.

### H3 · Interrupt and recover

1. Start without the device, connect it, then unplug during a held button.
   Expect waiting status, neutral axes, released buttons and zero rate.
2. Reconnect and move one axis. Repeat the unplug and reconnect sequence
   three times, once with the monitor hidden. Check for duplicate input.
3. With the device connected, put the Mac to sleep and wake it. Verify fresh
   discovery and the first subsequent input. Quit while idle and relaunch.
   Confirm the old session has released the device.

### H4 · Release smoke test

Quit Debug first. Launch the signed Release bundle with the Compact attached.
Check all axes and both buttons, close and reopen the monitor, unplug and
reconnect once, then quit. Verify that typing and scrolling in the frontmost
app remain unaffected throughout.

### Evidence to record

For each run, record the date, build identifier, macOS version, device model,
connection method, check IDs, expected and actual results, pass or fail,
and any regression test or follow-up. For H1 include the six sign pairs and
button mapping. For H2 include the performance measurements. Keep personal
identifiers out of shared results.

## Requirement coverage

Use the [acceptance requirements](Software%20Specification.md#3-acceptance-requirements)
as the pass criteria. See [P8 results](#p8-results) for the signed build.

| Requirements | Implementation | Evidence required | Result |
| --- | --- | --- | --- |
| R01 | P1, P5, P8 | Window and menu smoke tests, H4 | P5 window tests and P8 H4 passed. |
| R02–R05 | P3, P4, P5 | Discovery, access failures, stale sessions, H1 and H3 | H1 and automated adapter tests passed. P5 menu and window tests and P7 H3 passed. |
| R06–R09 | P2, P3, P4 | Decoder fixtures, overflow tests and H1 | Passed in P2–P4, including `burstAndRecovery` and `capturedMovementAndPartialRelease`. |
| R10 | P3, P5 | Clock tests and live rate display | Passed in P3 and P5 with clock tests and live USB rate display. |
| R11–R12 | P5, P6 | Presentation tests, accessibility review and H2 | Presentation, keyboard and accessibility checks passed. Operator accepted the live monitor in P6. |
| R13–R14 | P6 | Pose tests, fallback, Reduce Motion and H2 | Pose and fallback tests passed. Operator accepted the 3D view in P6. |
| R15–R16 | P5, P7 | Publication counts, latency and hidden-window measurements | Passed in P7. See H2.3 and the Instruments comparison. |
| R17–R18 | P3, P4, P7, P8 | Safety review, cancellation, retained resources, H3 and H4 | P7 safety review, cleanup checks, H3 and P8 H4 passed. |
| R19 | P1, P8 | Clean generation, Debug build and hostless tests | Passed in P8 without a team or profile. Both suites passed. |
| R20 | P8 | Signed bundle verification and H4 | Signature, profile, entitlements and H4 passed on 0.6.2 build 7. |
| R21 | P1, P7, P8 and every later milestone | Lines 100%, functions 100%, regions 100%, branches 100% with verified counts | Both production targets passed. See [P8 results](#p8-results). |

## Later milestones

Start each follow-up with tests against the [intended behavior](Software%20Specification.md#6-later-product-behavior).
Apply R21 independently to every follow-up and rerun it across the full product.

- [ ] **F1 · Calibration.** Replay H1 samples through a separate processing
  pipeline. Add center capture, per-axis tuning, preview and reset. Verify the
  raw monitor remains unchanged and values stay bounded at both extremes.
- [ ] **F2 · Profiles.** Define versioned local settings, application matching
  and an explicitly disabled default. Test switching, relaunch, damaged data and
  migration. Implement an output recorder and verify cancellation before F3 or F4.
- [ ] **F3 · Scrolling and shortcuts.** Add opt-in Core Graphics adapters.
  Verify permissions, repeat timing, direction, key ownership and stopping
  on every lifecycle transition in a disposable test app.
- [ ] **F4 · MIDI.** Add a Core MIDI adapter with explicit destination and channel
  selection. Test controller ranges, pitch bend, disconnection and feedback
  prevention using a local test receiver. This can follow F2 independently of F3.
- [ ] **F5 · Advanced mappings.** Specify conflict resolution, layers and chord
  timing. Test partial releases, profile switches and cancellation while held.
- [ ] **W1 · Wireless hardware.** Begin when hardware is available after P3.
  Inspect each cable, receiver and Bluetooth interface separately. Capture
  fixtures, check pairing visibility, power-off with receiver attached, sleep,
  wake and switching methods. Repeat H1–H4 per supported path. Enable only
  combinations that pass, without changing the monitor's input contract.
