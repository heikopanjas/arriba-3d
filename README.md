# Arriba3D

Arriba3D is a native macOS menu bar app for 3Dconnexion SpaceMouse devices.
It reads all six axes and both buttons on one USB SpaceMouse Compact.
Choose **Show Monitor** from the menu bar to see live signed counts,
zero-centered bars, left and right button states and reports per second.
A 3D cap follows the same readings. Wireless connections are simulated in tests only.

Arriba3D opens the Compact without exclusive access and sends no mouse,
keyboard or device output. Other software can still respond to the same
input. The hardware check required no permission changes on the test Mac.

## Build and run

Use macOS 15 or later with full Xcode selected, XcodeGen on your PATH and
the system Python 3 developer tool. The build was tested with Xcode 26.3,
Swift 6.2.4 and XcodeGen 2.49.1. No external runtime packages are required.

```sh
./build.sh debug
open .build/Products/Debug/Arriba3D.app
```

The menu bar shows an outlined Compact while waiting and a filled Compact
when connected. Plugging in the device automatically starts a session.
Unplugging clears the current input. Choose **Reconnect** to retry after an
error. The app has no Dock window.

The bars reach their limits at ±350 counts. The numbers always show the
actual readings. A quiet Compact can show zero reports per second while
connected. Closing the monitor stops display updates and keeps the device
open. **Show Monitor** brings the same window back with the latest input.
**Quit Arriba3D** closes the connection.

Use **Hide 3D** or **Show 3D** (⌘3) to switch between the full and compact
layouts. With Reduce Motion enabled, the monitor starts in compact mode.
The white mark points away from you at rest. The base stays fixed while the
cap slides, tilts and twists. The cap illustrates direction and magnitude.
Read the numbers for exact device counts. If the graphics are unavailable,
the numeric display stays usable.

## Tested hardware and limitations

The physical checks used one USB SpaceMouse Compact (`0x256F:0xC635`) on
an arm64 MacBook Pro running macOS 15.8.6. Use one Compact at a time.
Wireless models and receivers have no live connection support yet. The
monitor shows raw input without calibration, profiles, shortcuts, scrolling
or LED control.

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| No window after launch | Choose **Show Monitor** from the Compact icon in the menu bar. |
| Waiting for SpaceMouse | Confirm the USB Compact appears in System Information under USB. Reattach it and choose **Reconnect** if needed. |
| SpaceMouse in use by another app | Quit any software holding the device exclusively and choose **Reconnect**. |
| Access denied or device unavailable | Check for a macOS access prompt and reconnect the device. Arriba3D needs no permission to control other apps. |
| Input queue full | Choose **Reconnect** to start a fresh session. |
| Cursor moves while using the cap | Check other drivers and mapping apps. Arriba3D shares the USB device and sends no cursor events. |
| No 3D cap | Try **Show 3D** (⌘3). Reduce Motion starts the monitor with the cap hidden. |

## Development

Edit [project.yml](project.yml) to change targets or settings. The wrapper
regenerates the Xcode project. You can also run `xcodegen generate` and open
`Arriba3D.xcodeproj` in Xcode.

| Command | Result |
| --- | --- |
| `./build.sh debug` | Locally signed Debug app under `.build/Products/Debug/`. |
| `./build.sh test` | Hostless core tests and app-hosted Swift Testing tests. |
| `./build.sh coverage` | Coverage controls, two isolated test builds and exact counts under `.build/Coverage/`. |
| `./build.sh release` | Builds and verifies the signed local app under `.build/Products/Release/`. |

Debug and tests work without distribution credentials or hardware. Use a
logged-in macOS session for the hosted tests. Run `xcrun swift-format lint
--strict -r Arriba3D ArribaCore Tests Tools` to check Swift formatting.

### Signed local build

Release requires the Developer ID Application identity and private key for
the team in `project.yml` and the installed `Arriba 3D macOS` profile.
Keep signing assets outside the repository. Quit Debug before launching
Release so the menu bar item belongs to the build you intend to test.

```sh
./build.sh release
open .build/Products/Release/Arriba3D.app
```

The [verification script](Tools/Release/verify.py) checks the app and embedded
framework signatures, hardened runtime, entitlements, profile, bundle ID and
version. To recheck the existing bundle from the repository root, run
`/usr/bin/python3 -B Tools/Release/verify.py .build/Products/Release/Arriba3D.app`.
See the [P8 results](Docs/Implementation%20Plan.md#p8-results) for coverage
and hardware evidence. Packaging, notarization and publication are separate.

## Optional hardware check

With exactly one USB Compact attached, run this from the repository root
to inspect timestamped reports and decoded values in Terminal. It stops
after three minutes. The diagnostic writes no capture files and is excluded
from the app and automated test scheme.

```sh
mkdir -p .build
xcrun swiftc -swift-version 6 -module-cache-path .build/ModuleCache \
  ArribaCore/*.swift ArribaCore/HID/*.swift Tests/Hardware/*.swift \
  -o .build/CompactCheck
.build/CompactCheck
```

See the [verified axis and button mapping](Docs/Software%20Specification.md#4-device-and-report-contract).

### Recovery and performance checks

Run `./build.sh debug` first. Quit the regular app to isolate the check.
The separate [monitor check](Tests/Hardware/monitor.sh) uses the Debug
framework and the app’s window and rendering code. Run one mode at a time
from the repository root. The test process quits automatically.

| Command | Procedure |
| --- | --- |
| `Tests/Hardware/monitor.sh recovery` | Start unplugged. Follow [H3](Docs/Implementation%20Plan.md#h3--interrupt-and-recover). The window hides after input on the third connection and reopens on the next. Move once after wake. |
| `Tests/Hardware/monitor.sh restart` | With the Compact attached, check startup and an idle quit after four seconds. |
| `Tests/Hardware/monitor.sh motion` | Keep the 3D window visible. Wait for the prompt, then move gently and continuously until the 30-second countdown ends. |
| `Tests/Hardware/monitor.sh idle` | Leave the visible 3D monitor untouched for the 15-second sample. |
| `Tests/Hardware/monitor.sh hidden` | Leave the Compact untouched during the equivalent run without a visible window. |

The motion and idle checks enable 3D for the test window only. Timing uses
system uptime from the incoming USB callback to publication of the newest
sample. The check reports aggregate timings and counters without saving raw
input. Check the longest silent interval before accepting a continuous run.
See [P7](Docs/Implementation%20Plan.md#p7--verify-recovery-and-responsiveness)
for the measurement method and results.

## Coverage

Run `./build.sh coverage` before declaring any milestone complete. The command
prints the evidence directory. Its `summary.json` contains the source digest,
toolchain, build settings, target counts and branch locations. A failed
command or missing report blocks completion.

LLVM measures lines, functions and regions on unmodified production sources.
On the tested Swift toolchain LLVM emits no branch records for a known
decision. A separate SwiftSyntax pass instruments a disposable copy of each
production source, then runs the same tests and records observed outcomes.
The runner checks partial and complete fixtures before measuring the app.
The shipping app contains no probes.

The runner checks Xcode's Swift compiler file lists against the source
inventory. If LLVM omits a compiled file, SwiftSyntax must confirm that it
contains only declarations and no decisions. The report lists these files
separately. Missing executable sources fail the gate.

The branch visitor covers the current switch cases and fixtures for Boolean
conditions, optional binding and fallback, short-circuit operands, ternaries
and loops. It also checks return and throw outcomes for a single throwing
call in a `do` block with an unconditional `catch`.
Review new decision forms against the inventory and extend the visitor and
control fixtures before relying on them. Unsupported constructs such as
pattern conditions, grouped switch cases and conditional compilation block
the run. A file with no decisions has no branch percentage.

See the [software specification](Docs/Software%20Specification.md),
[implementation plan](Docs/Implementation%20Plan.md) and [MIT license](LICENSE).
