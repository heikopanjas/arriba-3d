# Project Instructions for AI Coding Agents

**Last updated:** 2026-12-29 01:33:11 CET

<!-- {preamble} -->

<!-- {fragment preamble.md} -->
# ⚠️ Before You Start

Run `/init-session` at the beginning of each new session, OR read this entire file before proceeding.

**DO NOT** make code changes or commits until you have done one of the above.
<!-- {/fragment} -->

<!-- {mission} -->

<!-- {fragment mission-statement.md} -->
## Mission Statement

Arriba3D is a native macOS menu bar utility for 3Dconnexion SpaceMouse devices.
Its first milestone is a live monitor for all six axes and both buttons over USB,
starting with the SpaceMouse Compact without requiring 3DxWare. Wireless models
are planned. Verify each connection mode on hardware before claiming support.

The longer-term goal is to switch profiles with the active app. Each profile
can map movements and buttons to scrolling, keyboard shortcuts or MIDI controls,
with adjustable sensitivity, dead zones and response curves.
<!-- {/fragment} -->

<!-- {fragment technology-stack.md} -->
## Technology Stack

- **Language:** Swift
- **Build:** XcodeGen. Define targets, schemes and build settings in the root `project.yml`. Run `xcodegen generate` before building or testing with `xcodebuild`. Treat `Arriba3D.xcodeproj` as generated output.
- **App bundle ID:** `com.panjas.arriba3d`
- **Release signing:** For Developer ID distribution, use team `8J2G689FCZ`, identity `Developer ID Application` and profile specifier `Arriba 3D macOS` on the app target only. Keep the profile local and independent of Debug builds and tests. Enable hardened runtime and disable base entitlement injection on the Release app to keep debugger access out of the signed bundle.
- **Interface:** SwiftUI with `MenuBarExtra` and one AppKit window hosting the SwiftUI monitor
- **Device input:** IOKit HID behind a read-only Swift connection interface, starting with USB
- **Planned outputs:** Core Graphics for scroll and keyboard events, Core MIDI for MIDI messages
- **Version Control:** Git
- **Dependencies:** Use Apple frameworks and the Swift standard library. No third-party packages are planned.
- **License:** [MIT](LICENSE). Omit the year from the project copyright notice.
<!-- {/fragment} -->

## Session Protocol

When starting a new session, read this entire file and confirm you have
understood the project instructions before proceeding. Summarize the project
purpose and key conventions briefly. Do not make changes until you have
confirmed your understanding.

<!-- {principles} -->

<!-- {fragment core-principles.md} -->
## Primary Instructions

- Avoid making assumptions. If you need additional context to accurately answer the user, ask the user for the missing information. Be specific about which context you need.
- Always provide the name of the file in your response so the user knows where the code goes.
- Always break code up into modules and components so that it can be easily reused across the project.
- All code you write MUST be fully optimized. ‘Fully optimized’ includes maximizing algorithmic big-O efficiency for memory and runtime, following proper style conventions for the code, language (e.g. maximizing code reuse (DRY)), and no extra code beyond what is absolutely necessary to solve the problem the user provides (i.e. no technical debt). If the code is not fully optimized, you will be fined $100.

### Working Together

This file (`AGENTS.md`) is the primary instructions file for AI coding assistants working on this project. Agent-specific instruction files (such as `CLAUDE.md`, `.github/copilot-instructions.md`, `.cursorrules`) reference this document, maintaining a single source of truth.

When initializing a session or analyzing the workspace, refer to instruction files in this order:

1. `AGENTS.md` (this file - primary instructions and single source of truth)
2. Agent-specific reference file (if present - points back to AGENTS.md)

### Update Protocol (CRITICAL)

**PROACTIVELY update this file (`AGENTS.md`) as we work together.** Whenever you make a decision, choose a technology, establish a convention, or define a standard, you MUST update AGENTS.md immediately in the same response.

**Update ONLY this file (`AGENTS.md`)** when coding standards, conventions, or project decisions evolve. Do not modify agent-specific reference files unless the reference mechanism itself needs changes.

**When to update** (do this automatically, without being asked):

- Technology choices (build tools, languages, frameworks)
- Directory structure decisions
- Coding conventions and style guidelines
- Architecture decisions
- Naming conventions
- Build/test/deployment procedures

**How to update AGENTS.md:**

- Maintain the "Last updated" timestamp at the top
- Add content to the relevant section (Project Overview, Coding Standards, etc.)
- Log every change in the "Recent Updates & Decisions" log in `UPDATES.md` with:
  - Date (with time if multiple updates per day)
  - Brief description
  - Reasoning for the change
- New log entries go directly below the changelog marker in `UPDATES.md`, newest first; load the `recent-updates` skill for the full rules
- Preserve the AGENTS.md structure: title header → timestamp → main instructions
<!-- {/fragment} -->

<!-- {fragment best-practices.md} -->
## Best Practices

### When Updating This Repository

1. **Maintain Consistency**: Keep code style consistent across the codebase
2. **Test First**: Write tests before implementing features when applicable
3. **Document Changes**: Update documentation when changing functionality
4. **Code Review**: Review the diff for input handling, device cleanup and unintended output. Report which automated and hardware checks ran.
5. **Date Changes**: Update the "Last updated" timestamp in this file when making changes
6. **Log Updates**: Add entries to the "Recent Updates & Decisions" log in `UPDATES.md`

### Development Guidelines

- Track the project skills in `.agents/` and their slopctl metadata in `.slopctl/` together. Preserve managed files as installed.
- Follow the [software specification](Docs/Software%20Specification.md) and [implementation plan](Docs/Implementation%20Plan.md) for the read-only monitor. Use the phase and requirement IDs to track verification.
- Use macOS 15+ and Swift 6. Keep the `Arriba3D` app, `ArribaCore` framework, hostless `ArribaCoreTests` and app-hosted `Arriba3DTests` in `project.yml`. Use its `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` for versioning.
- Run `./build.sh debug`, `test`, `coverage` or `release` from the repository root. Products, generated coverage evidence and intermediate files stay under `.build/`. Keep generated Xcode projects and signing assets out of Git.
- Keep `Tools/Release/verify.py` in the coverage digest. Run it automatically after `./build.sh release` builds the app. Check the signed app and embedded framework, hardened runtime, entitlements, embedded profile identifiers and expiry, bundle ID and version before the physical Release test.
- Keep raw axis values and button states available to the monitor. Apply dead zones, sensitivity and response curves only when mapping input to actions.
- Keep HID processing independent of SwiftUI refreshes. Publish the latest state on the main actor and clear it on disconnect.
- Keep presentation calculations in `ArribaCore/MonitorPresentation.swift` and `MonitorAxis.swift`. Clamp bar travel only. Use one complete sample for every control.
- Own a single reusable `MonitorWindow` in the app delegate. Observe the session directly in the menu and status icon, with one status subscription for the monitor. Bring the window forward on the active Space even when the accessory app is inactive. Limit motion updates in `MonitorModel` to 60 per second, skip unchanged frames and suspend the timer when hidden or disconnected. Opening the monitor must never restart discovery.
- Derive the absolute cap pose from the same raw sample as the bars in `ArribaCore/CapPose.swift`. Project the original geometry through a fixed orthographic camera in Core Graphics. Cache one image per renderer, keyed by pose and display scale. Keep the numeric controls available with 3D hidden, Reduce Motion enabled or rendering unavailable.
- Check the actual menu title and window visibility after changes to app startup or menu wiring. Verify the accessibility roles and values of SwiftUI controls in the hosted tests.

### SpaceMouse connection design

Keep the model, connection method and report format independent. A single
[SpaceMouse Wireless Bluetooth Edition](https://3dconnexion.com/us/product/spacemouse-wireless/)
can use a cable, a Universal Receiver or Bluetooth. A receiver itself appears
on USB, so a USB transport alone cannot identify the attached controller.

| Component | Responsibility |
| --- | --- |
| Discovery | Match supported endpoints, open a connection and select a decoder from the verified device and report layout. |
| Connection | Own one open endpoint, handle transport framing and deliver ordered input reports. Keep IOKit handles and callbacks here. |
| Decoder | Validate report IDs and sizes, merge partial updates and return complete raw snapshots for one session. |
| Session | Own the active connection and decoder. Publish device details, connection status and snapshots to the monitor. |

The following Swift contracts live in `ArribaCore/`. Each call to `read()`
returns one report, returns `nil` on removal or throws on failure. The payload
excludes the report ID. A single task reads sequentially. Closing is idempotent
and must unblock a pending read, including on task cancellation.

```swift
public enum ConnectionMethod: Sendable {
    case cable
    case receiver
    case bluetooth
}

struct InputReport: Sendable {
    let id: UInt8
    let payload: [UInt8]
}

protocol SpaceMouseConnection: Sendable {
    var model: String { get }
    var method: ConnectionMethod { get }
    func read() async throws(ConnectionFailure) -> InputReport?
    @MainActor func close() -> Void
}

struct SpaceMouseState: Sendable, Equatable {
    var translation: SIMD3<Int32> = .zero
    var rotation: SIMD3<Int32> = .zero
    var pressedButtons: Set<Int> = []
}

protocol SpaceMouseDecoder {
    mutating func decode(_ report: InputReport) -> SpaceMouseState?
}
```

- Start with the Compact (`0x256F:0xC635`, Generic Desktop multi-axis controller).
  Its translation, rotation and button reports update separate fields. Preserve
  the others. Reject malformed or unknown reports without changing state.
  Keep axis ranges and button numbering in the device definition.
- The Compact decoder matches the report ID and exact payload length together.
  Supply six bytes for ID 1 or 2 and two bytes for ID 3, excluding the ID.
  Preserve signed counts outside the advertised range. H1 verified button 1
  on the left and 2 on the right. USB callbacks include the ID. Require 7,
  7 or 3 bytes respectively and verify the prefix before stripping it.
- Keep IOKit service matching, nonexclusive opens, input callbacks and synchronous
  close on the main run loop in `ArribaCore/HID/`. Stop discovery on sleep and
  termination. Rescan on wake or Reconnect. Keep the existing endpoint while
  present and select the lowest registry ID when starting a session.
- Use the supplied template PDFs in `Arriba3D/Assets.xcassets/`. Use the
  outline while disconnected and the filled Compact when connected.
- Allocate a fresh session ID and neutral decoder on each open. Keep one active
  session for the monitor. Invalidate its ID and reset input before cleanup
  on removal, read failure, cancellation or switching endpoints.
  Close the connection on every exit path. Ignore late input and completion
  from older sessions, even for the same model.
- Process every report in order before coalescing snapshots for display. Never
  drop a partial update to make room for a different axis or button report.
  The USB queue holds 256 reports. Overflow fails the session and clears input.
  Only send complete snapshots and device metadata to the UI.
- Connect only to a verified controller interface. An idle receiver does not
  establish a connection. Confirm the paired device and its availability before
  publishing input. Silence alone cannot distinguish sleep from a stationary cap.
- Reuse the HID adapter and decoder wherever the observed reports allow it.
  Verify each wireless mode's identity, framing, button mapping and sleep/wake
  behavior before enabling it. Keep transport-specific logic out of SwiftUI.

### Security & Safety

- Never include API keys, tokens, or credentials in code
- Always require explicit human confirmation before commits
- Maintain conventional commit message standards
- Keep change history transparent through commit messages
- Keep the monitor read-only. Match only supported devices and request macOS permissions only when an enabled feature needs them.
- Send actions only for an enabled profile. Stop continuous output and release any simulated keys when the device disconnects, the profile changes or the app quits.

### Testing

**Mandatory completion gate.** Every milestone and the product require 100%
automated test coverage **independently for lines, functions, regions and
branches** across all first-party production targets, including UI and hardware
adapters. Do not mark work complete with any missed item, missing evidence or
unsupported metric. Compare exact counts. No rounding, averaging, shrinking
scope or substituting manual checks for automated coverage.

Design each feature for deterministic tests from the start. Inject hardware,
time and system services. Test success, failure, cancellation and recovery,
including the real adapter and UI code. Verify branch measurement against
known decisions before trusting the results. Follow the
[coverage procedure](Docs/Implementation%20Plan.md#automated-coverage-gate)
and record all four counts for the candidate being assessed.

Use `./build.sh coverage` for the gate. The Python 3 runner in `Tools/Coverage/`
checks LLVM counts on the original code and measures branch outcomes on a
separate SwiftSyntax-instrumented copy. Review the decision inventory against
source changes. Qualify new branch forms in `Tests/Coverage/` before using
them in production. Keep probes out of normal builds.
Verify all sources against the compiler file lists. A compiled source absent
from LLVM must pass the declaration-only syntax check and have zero decisions.

Use Swift Testing for automated tests. Keep the default suite runnable without
a connected SpaceMouse or permission to control other apps. Set
`ARRIBA_SIMULATED=1` in the XcodeGen test action to suppress live discovery.
Keep the live entry points under `Tests/Hardware/` outside the app and test
scheme. The hostless suite tests the pure `Monitor/ReportMetrics.swift`
calculations. Build Debug before using `Tests/Hardware/monitor.sh`.
Use a monotonic clock, one generation per open and the newest accepted
report sequence per publication. Report pending input separately from the
display rate. Keep raw input and local Instruments traces out of Git.

- Put unit tests under `Tests/` alongside fixtures for each supported report format. Check signed axis values, both buttons, neutral input and malformed reports.
- Use simulated input and recorded output in integration tests under `Tests/` to verify profile changes and disconnects without sending real events.
- Replay reports through simulated connections. Test switching methods, stale input and removal callbacks, cancellation during a read and reconnecting at neutral.
- Add a regression test for each reproducible decoding or mapping bug.
- For hardware checks, move each axis in both directions, release the cap, press both buttons separately and together, then unplug and reconnect the device. Verify that the monitor returns to neutral and resumes updates.

### Documentation

- Explain non-obvious HID report layouts, axis directions and device quirks near the decoding code.
- Use Swift DocC comments (`///`) on public APIs. Document units, ranges and side effects where relevant.
- Keep `README.md` current as setup, supported hardware, permissions and user-facing controls change. Distinguish available features from planned ones.
- Changelog: maintained in `UPDATES.md` (see the `recent-updates` skill)
<!-- {/fragment} -->

<!-- {languages} -->

<!-- {fragment swift-skills-hint.md} -->
## Swift Coding Standards

Load the `swift-coding-conventions` skill before writing, reviewing, or refactoring Swift code.
Load the `swift-build-commands` skill when building or running the project.
<!-- {/fragment} -->

<!-- {integration} -->

<!-- {fragment git-workflow-summary.md} -->
## Commit Protocol

- **NEVER commit automatically** — always wait for explicit user confirmation
- Stage changes, write a conventional commits message (max 50-char subject, 72-char body lines), then commit
- Load the `git-workflow` skill for the full message format, character limits, and examples before committing
- Never add co-authorship trailers or any attribution naming an AI coding agent to commit messages
<!-- {/fragment} -->

<!-- {fragment github-workflow-summary.md} -->
## GitHub Workflow

Load the `github-workflow` skill before any GitHub interaction or when setting
up or reviewing GitHub Actions builds and releases. Use the GitHub CLI (`gh`)
exclusively for GitHub operations, including `gh api` when needed. Use Git
for local repository work. Derive checks, build steps and release files
from each project's own requirements.
<!-- {/fragment} -->

<!-- {fragment recent-updates-summary.md} -->
## Recent Updates & Decisions

Project decisions and notable changes are logged in `UPDATES.md`, below its changelog marker. The log is append-only: add new entries at the top, never edit or delete existing ones, and keep the "Last updated" timestamp in `AGENTS.md` in sync. Load the `recent-updates` skill for the entry format and full rules.
<!-- {/fragment} -->

<!-- {fragment semantic-versioning-summary.md} -->
## Semantic Versioning

Automatically bump the project version after every code change and include it in the same commit. Load the `semantic-versioning` skill for the full PATCH/MINOR/MAJOR decision rules.
<!-- {/fragment} -->
