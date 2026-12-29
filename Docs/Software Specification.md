# Arriba3D software specification

**First milestone** · 0.2.0 live monitor · **Status** · Local release candidate 0.6.2 build 7 verified · **Date** · 2026-12-29

[Implementation plan](Implementation%20Plan.md) · [Hardware checks](Implementation%20Plan.md#hardware-checks) · [Project conventions](../AGENTS.md)

## 1. Product and scope

Arriba3D turns a 3Dconnexion SpaceMouse into a configurable controller for Mac
apps. The first release answers a simpler question. When I move the cap or
press a button, what does my Mac actually receive?

The user can plug in a SpaceMouse Compact, open the monitor from the menu bar
and see each movement as signed values, centered bars and a moving 3D cap.
They can unplug the controller, connect it again and continue without restarting
Arriba3D. No action reaches the frontmost application.

| Scope | Deliverable |
| --- | --- |
| First milestone | One USB Compact at a time, six raw axes, two buttons, connection status, measured report rate, 3D view and automatic reconnection. |
| Later milestones | Per-device calibration, per-app profiles, scrolling, shortcuts, MIDI, advanced mappings and verified wireless connections. |
| Outside the first milestone | Device configuration, LED writes, pairing, firmware updates, simultaneous control by multiple devices, a system extension, a background daemon and launch at login. |

P1 established the app shell, framework, automated tests and coverage runner.
P2 verified the Compact decoder with synthetic reports and raw button numbers.
P3 and P4 added session management and USB input in 0.4.0 build 3. The
menu reports the model, method and connection status. H1 verified the
wired Compact. P5 added the numeric monitor in 0.5.0 build 4. It displays the
latest complete sample in a reusable window. P6 adds the 3D cap in 0.6.0
build 5. The operator confirmed the live monitor on the USB Compact.
P7 verified recovery and measured 7.71 ms p95 callback-to-publication
latency across 1,030 motion samples on the development Mac. See the
[P7 record](Implementation%20Plan.md#p7--verify-recovery-and-responsiveness)
for the conditions and limits of that measurement. [P8](Implementation%20Plan.md#p8-results)
verified the local Developer ID build, embedded profile, entitlements and
100% line, function, region and branch coverage on both production targets.
The signed app passed the H4 hardware check, completing R01–R21.

**Planning assumptions.** The proposed baseline is macOS 15, with a 3D cap
in the first milestone. The 60 Hz publication limit and 50 ms latency target
are initial engineering budgets. Revisit them against the first measured build.
The 0.2.0 label describes the planned feature set. Track the actual build
version separately as implementation changes land.

## 2. First-run experience

1. Launch Arriba3D. A menu bar item reports the current connection state.
2. Choose **Show Monitor**. If the device is absent, the window stays open and
   asks the user to connect a supported SpaceMouse.
3. Connect the Compact. Verify its name and connection method, then gently
   push, lift, tilt or twist the cap. The bars, values and cap move together.
4. Hold both buttons, release one and then the other. Each indicator follows
   its own button. Release the cap and inspect its raw resting values.
5. Close the window. Reopening it shows the latest state. Choose
   **Quit Arriba3D** to end monitoring and release the device.

### Monitor layout

Illustrative values. H1 confirmed the left and right button labels.

```text
SpaceMouse Compact                         USB · Connected

Translation             Raw         Cap
X   ────────┼━━━━───   +175         ┌─────────────────────┐
Y   ──────━━┼───────    −88         │                     │
Z   ────────┼───────      0         │  Live 3D view       │
                                    │  of the cap and     │
Rotation                            │  stationary base    │
Rx  ────────┼━━─────    +88         │                     │
Ry  ────────┼───────      0         └─────────────────────┘
Rz  ────━━━━┼───────   −175

Left · Pressed      Right · Released       84 reports/s
```

## 3. Acceptance requirements

The identifiers below link to tasks and checks in the implementation plan.
The first milestone requires all of R01–R21 to pass. Hardware observations
must be recorded separately from simulated results.

### Application and connection

| ID | Required behavior |
| --- | --- |
| R01 | Run as a native macOS 15+ menu bar app. Offer status, Show Monitor and Quit. Repeated Show Monitor commands focus a single window. Closing the window keeps the app running. |
| R02 | Discover a supported Compact at launch and on hot-plug without requiring 3DxWare. Open only the selected controller interface, read-only and without seizing it. Ignore unrelated HID devices. |
| R03 | Keep one active connection. Retain the current device if another appears. With multiple eligible candidates and no active session, select deterministically by endpoint ID. Never combine input across devices. |
| R04 | Show device name, connection method and status. Distinguish absence, opening, connected, access denied and other failures. Provide Retry after an error and recover on a new attachment. |
| R05 | On removal, failed read, cancellation, sleep or device change, invalidate the old session, clear all displayed input and close the connection. Rediscover on wake. Ignore stale callbacks even from an identical replacement. |

### Input fidelity

| ID | Required behavior |
| --- | --- |
| R06 | Decode signed translation X, Y, Z and rotation Rx, Ry, Rz in device order. Preserve raw counts, including small offsets near zero. No calibration, axis inversion, smoothing or dead zone in this view. |
| R07 | Track both buttons independently, including simultaneous presses and partial release. Verify left and right against physical input before assigning those labels. |
| R08 | Update only the fields carried by each valid report. Preserve the other fields within the same session. A new session starts with zero axes and no pressed buttons. |
| R09 | Ignore malformed lengths and unknown report IDs without changing state. On loss of report ordering or queue overflow, clear the session and surface a recoverable error. Never let a dropped release leave a held control displayed. |
| R10 | Count accepted input reports once each, including repeats. Show reports per second over elapsed monotonic time, refreshing about once a second. Reset the counter on session change. A silent interval reads zero and leaves the connection intact. |

### Presentation and responsiveness

| ID | Required behavior |
| --- | --- |
| R11 | Show six labeled, zero-centered bars and signed integer values in translation and rotation groups. Clamp only visual travel at the device range. Keep the actual value readable beyond the scale. |
| R12 | Show each button with a text state and a visual indicator. Give status, axes and buttons accessible names and values. Support keyboard navigation, light and dark appearance, and cues independent of color. |
| R13 | Render a simple original cap over a fixed base with a visible orientation mark. Translate and rotate from the same snapshot used for the bars. A held input holds the pose. Zero input restores the rest pose without accumulated drift. |
| R14 | Let users hide the 3D view. Honor Reduce Motion by defaulting to the numeric and bar display without animated transitions. If rendering fails, keep all raw controls usable. |
| R15 | Process input independently of display updates. Limit motion-driven UI publication to 60 updates/s. Stop drawing when hidden. Show the latest state upon reopening without replaying intermediate frames. |
| R16 | On the development Mac, target a 95th percentile of at most 50 ms from HID callback to visible-window UI state publication during 30 seconds of continuous input. Measure with a monotonic clock. Exclude hidden windows and report the sample count. |

### Safety and delivery

| ID | Required behavior |
| --- | --- |
| R17 | Monitor only the selected controller. No HID output or feature writes, synthetic keyboard or scroll events, MIDI messages, network traffic, persistent input logs or proactive Accessibility requests. Explain access failures without asking for unrelated permissions. |
| R18 | Close every connection on every exit path. Closing twice is safe. Cancellation unblocks a pending read. Repeated plug cycles create no duplicate readers, growing backlog or retained device handles. |
| R19 | Generate the Xcode project from `project.yml`. Debug builds and Swift Testing run without hardware, a distribution profile or permission to control other apps. Include deterministic fixtures and a simulated connection. |
| R20 | Build a launchable macOS Release app with bundle ID `com.panjas.arriba3d`. Verify its Developer ID signature, embedded profile and entitlements, then repeat the physical smoke test. Keep local validation separate from public distribution. |
| R21 | Every milestone and the product require 100% automated line, function, region and branch coverage. Each metric passes independently. Any gap or unverified metric blocks completion. |

### Coverage acceptance

Apply R21 to all first-party production code, including startup, SwiftUI,
rendering, HID callbacks, cleanup and future output adapters. Keep tests,
fixtures and external dependencies outside the production denominator.

| Metric | Required evidence |
| --- | --- |
| Lines | Every executable line ran. |
| Functions | Every measured function, method and closure ran. |
| Regions | Every executable source region ran, including separate regions on the same line. |
| Branches | Every decision outcome ran, including implicit alternatives and short-circuit paths. |

For each metric, compare covered and total counts for the same source revision.
No averaging or rounding. Confirm that the report includes all production
files and targets. A zero denominator requires independent evidence that the
scope contains no applicable items. Missing instrumentation cannot pass.

Use assertions to verify results and side effects on each path. Manual
hardware observations and requirement checks remain separate evidence.
Neither replaces the [automated coverage gate](Implementation%20Plan.md#automated-coverage-gate).

## 4. Device and report contract

The attached Compact's USB HID descriptor was inspected on 2026-12-28.
The [H1 hardware check](Implementation%20Plan.md#h1--identify-reports-and-controls)
on 2026-12-29 verified callback framing, idle behavior and physical controls.

| Property | Observed value |
| --- | --- |
| Vendor and product | `0x256F` and `0xC635` |
| Usage page and usage | Generic Desktop `0x01`, Multi-axis Controller `0x08` |
| Maximum input report | 7 bytes including the report ID |
| Logical axis range | −350 through +350 counts |

The connection delivers an ID and a payload that excludes the ID. Normalize
the callback once using the actual observed framing. The first data byte can
equal the ID, so byte equality alone cannot determine whether a prefix is present.

| ID | Payload | Interpretation |
| --- | --- | --- |
| `0x01` | 6 bytes | Three little-endian signed 16-bit integers for X, Y, Z. |
| `0x02` | 6 bytes | Three little-endian signed 16-bit integers for Rx, Ry, Rz. |
| `0x03` | 2 bytes | Buttons 1 and 2 occupy bits 0 and 1 of the first byte. Ignore 14 padding bits. |
| `0x04` | Output | LED control. Never send this report from the monitor. |

For the USB Compact each callback supplied the ID separately and again as the
first byte. Require 7 bytes for translation or rotation and 3 for buttons,
check the prefix and strip exactly one byte. Reject short reports. The cap
was silent during the five-second idle check and reported neutral on release.

| Raw axis | Negative | Positive |
| --- | --- | --- |
| X | Slide left | Slide right |
| Y | Slide away | Slide toward the operator |
| Z | Lift | Press down |
| Rx | Tilt forward | Tilt back |
| Ry | Tilt right | Tilt left |
| Rz | Twist counterclockwise from above | Twist clockwise from above |

Button 1 is left and button 2 is right. The first payload byte changed from
`03` to `02` to `00` when releasing left first, then right. Some motions
excite several axes. Keep all raw fields intact for the display.

### Worked decoder example

Apply these **synthetic** payloads in sequence to one fresh decoder. Each row
shows the entire expected state after processing the report.

| ID | Payload in hex | Translation | Rotation | Buttons |
| --- | --- | --- | --- | --- |
| `01` | `01 00 FF FF 5E 01` | (1, −1, 350) | (0, 0, 0) | None |
| `02` | `A2 FE 00 00 02 00` | (1, −1, 350) | (−350, 0, 2) | None |
| `03` | `03 00` | (1, −1, 350) | (−350, 0, 2) | 1 and 2 |
| `03` | `02 00` | (1, −1, 350) | (−350, 0, 2) | 2 |
| `01` | `00 00` | (1, −1, 350) | (−350, 0, 2) | 2 |
| `03` | `00 00` | (1, −1, 350) | (−350, 0, 2) | None |

The short fifth report is rejected. The accepted report count is five.

## 5. Architecture and lifecycle

The [Swift contracts](../AGENTS.md#spacemouse-connection-design) define the
boundary between device-specific code and the rest of the app.

```text
IOKit discovery → matched endpoint + device definition
                          ↓
              SpaceMouseConnection.read()
                          ↓ ordered InputReport
              SpaceMouseDecoder.decode()
                          ↓ complete SpaceMouseState
              Session owner + rate counter
                          ↓ latest snapshot and status
              Main-actor monitor model
                   ↙          ↓          ↘
              Menu bar    Raw controls    3D cap
```

**ArribaCore** owns discovery, framing, decoding and lifecycle. A device
definition describes verified matching criteria, axis ranges, button names
and decoder selection. A connection owns exactly one open endpoint. It copies
input before the callback buffer is reused. Keep OS handles, callback memory
and teardown on their owning execution context.

**One session owner** serializes changes. Assign a generation before starting
each asynchronous open. Check it after every suspension that can outlive the
session, including opening, reading, publishing and cleanup. Close an obsolete
open result without replacing the current connection. Use a bounded queue and
one sequential reader per active endpoint. Coalesce only complete display
snapshots. Deliver lifecycle changes promptly even when rendering is paused.

**Arriba3D** owns the menu, window and presentation. It consumes snapshots,
status and display metadata. It never interprets report IDs. The menu and
icon observe the session directly. A separate status subscription clears the
monitor on connection changes.
While connected and visible, a main-run-loop timer samples the latest state.
A monotonic check limits motion updates to 60 per second. Unchanged samples
cause no publication. Closing or fully covering the window stops the timer
and leaves discovery and decoding active. Reopening samples immediately.

### Cap geometry and motion

The fixed orthographic camera looks down from the operator’s right. The
world axes point right, up and toward the operator. Scale each raw axis
by 350 and clamp the fraction to [−1, 1] for the illustration only.
The radius of the cap is one display unit. The following limits emphasize
small movements and do not represent physical travel or measured angles.

| Input | Visual transform at +350 |
| --- | --- |
| X | 0.38 radii right |
| Y | 0.38 radii toward the operator |
| Z | 0.24 radii down |
| Rx | 13° backward about world X |
| Ry | 13° left about world Z |
| Rz | 30° clockwise from above about world Y |

Apply Rx, Ry and Rz in that order around the cap pivot, then translate
in world coordinates. Recompute from rest for each sample. A fixed base
and a white arrow on the cap make twist visible. Core Graphics projects
the circular surfaces and the arrow using the same camera. Reuse the last
bitmap while pose and display scale remain unchanged.

**Show 3D** and **Hide 3D** share the ⌘3 shortcut. The numeric layout is
480 points wide and the full layout is 748 points wide. Reduce Motion
starts the monitor in numeric mode. A missing bitmap leaves the controls
and recovery actions available.

### Connection states

| State or event | Expected response |
| --- | --- |
| Searching | Display “Waiting for SpaceMouse” with neutral controls. Listen for new matches without polling. |
| Opening | Show the candidate model. No stale values from an earlier connection. |
| Connected | Publish neutral state immediately. Process valid reports. Silence by itself causes no transition. |
| Unsupported device | Leave it unopened. If a recognized model has an unverified layout, explain that the layout is unsupported. |
| Denied or busy | Display the specific failure and a retry action. Suggest closing a competing app only when the error indicates contention. |
| Removal or read failure | Invalidate the generation and reset input and rate before closing synchronously on the main run loop. Resume discovery on removal. Expose Retry on failure without a tight reopen loop. |
| Sleep and wake | Stop the session before sleep. Rescan on wake and open with a new generation. |
| Quit | Stop discovery, cancel reads, close the endpoint and stop all publishing. |

### Wireless extension

Keep model, method and report layout independent. The
[SpaceMouse Wireless Bluetooth Edition](https://3dconnexion.com/us/product/spacemouse-wireless/)
can connect by cable, Universal Receiver or Bluetooth. Test each path separately.
A receiver can remain visible after its controller powers down. Require evidence
of a paired, available controller. Treat battery readings as optional metadata.
Never infer that a USB endpoint is wired or reuse Compact IDs, ranges or
decoders without checking the actual interface.

## 6. Later product behavior

These are proposed follow-up milestones. Their order can change as hardware
and user feedback become available. They add no output permissions to 0.2.0.

| Area | Intended behavior | Proof of completion |
| --- | --- | --- |
| Calibration | Maintain a separate processed value per axis with center correction, dead zone, inversion, sensitivity and curve. Allow reset. | The same capture produces unchanged raw counts and predictable processed values at the center, thresholds and extremes. |
| Profiles | Opt in per application using bundle ID. Store versioned settings locally with a disabled fallback. | Switching to an unconfigured app stops all actions. Invalid settings recover safely after relaunch. |
| Scrolling and shortcuts | Map axis motion to horizontal or vertical scrolling and buttons to key actions. Request permission when the user enables an action that needs it. | A recording test sink observes the intended direction, press and release exactly once. Disabling access stops output. |
| MIDI | Map axes to configurable Core MIDI destinations, channels and controller ranges, with optional pitch bend. | A test receiver observes the expected minimum, center and maximum. Missing destinations cannot redirect output silently. |
| Advanced controls | Support modifier layers and button combinations with clear precedence and conflict feedback. | Overlapping mappings resolve deterministically with no stuck modifiers. |
| Wireless | Enable only tested model and connection combinations. Preserve the same monitor and mapping interfaces. | Each enabled method passes the hardware checks plus disconnect, sleep, wake and method switching. |

All future output must stop on profile deactivation, app change, device loss,
sleep and quit. Cancel repeats, end scrolling and release only the keys the app
pressed. A delayed task from an old session must never restart an action.
