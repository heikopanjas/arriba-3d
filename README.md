# Arriba3D

Arriba3D is a native macOS menu bar app for 3Dconnexion SpaceMouse devices.
The menu shows a fixed waiting message and **Quit Arriba3D**. ArribaCore
decodes synthetic Compact reports for all six axes and buttons 1 and 2.
Device discovery, USB input and the live monitor are planned. The app does
not access a controller or request input permissions.

## Build and run

Use macOS 15 or later with full Xcode selected, XcodeGen on your PATH and
the system Python 3 developer tool. The build was tested with Xcode 26.3,
Swift 6.2.4 and XcodeGen 2.49.1. No external runtime packages are required.

```sh
./build.sh debug
open .build/Products/Debug/Arriba3D.app
```

Look in the menu bar for the movement icon. The app has no Dock window.
Edit [project.yml](project.yml) to change targets or settings. The wrapper
regenerates the Xcode project. You can also run `xcodegen generate` and open
`Arriba3D.xcodeproj` in Xcode.

| Command | Result |
| --- | --- |
| `./build.sh debug` | Locally signed Debug app under `.build/Products/Debug/`. |
| `./build.sh test` | Hostless core tests and app-hosted Swift Testing tests. |
| `./build.sh coverage` | Coverage controls, two isolated test builds and exact counts under `.build/Coverage/`. |
| `./build.sh release` | Signed local app under `.build/Products/Release/`. Requires the matching Developer ID Application identity and installed `Arriba 3D macOS` profile. |

Debug and tests work without distribution credentials or hardware. Use a
logged-in macOS session for the hosted tests. Run `xcrun swift-format lint
--strict -r Arriba3D ArribaCore Tests Tools` to check Swift formatting.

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
and loops. It is specific to the Swift syntax qualified by the project.
Review new decision forms against the inventory and extend the visitor and
control fixtures before relying on them. Unsupported constructs such as
pattern conditions, grouped switch cases and conditional compilation block
the run. A file with no decisions has no branch percentage.

See the [software specification](Docs/Software%20Specification.md),
[implementation plan](Docs/Implementation%20Plan.md) and [MIT license](LICENSE).
