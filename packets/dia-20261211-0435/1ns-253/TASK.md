# 1ns-253 `CALLER-video`: the presenter's `[gorav]` line, printed by the presenter itself

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under architect block **dia-20261211-0205 B**, following 1ns-252 for the subtitle module.

## Why this card, and why the presenter prints its own line

The path map (`docs/bridge/GORAV-PATH-MAP.md`) records the corrected finding: the `[gorav]` channel exists (`GorAVCore` carries `GorAVLogLines` and `GorAVLogSink` and prints `[gorav] open/decode/present`, gor links it, capture is a `dup2` of stdout and stderr at `Controller/Session.swift:143-181`), but **no module emits its own line**, so no video row can satisfy the product definition's third condition today. This module is one step further along than the subtitle module and the reason matters: `MetalPresenter.presentHeartbeatLine(now:)` at `MetalPresenter.swift:1447` already builds a heartbeat line, its own comment says "the shell heartbeat, which calls this once per beat", and **nothing in the 136 files calls it**. The producer exists and has no caller, which is exactly why the owner's diag bundle shows nothing from the video path.

So this card does not add a caller for the heartbeat; it gives the presenter a line it prints itself, on a cadence derived from frame time it already receives. That way reach does not depend on a shell call that does not exist, and the line cannot flood a support bundle at 60 fps.

## Base pin

- Snapshot directory: `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71`.
- File cut from: `Sources/GorAVMetalPresenter/core/MetalPresenterTelemetry.swift`, sha256 `8614772792fec5d4821eac17f72a9b03d1824c75afd75db1b4ed709437d6d644`. `files/base-MetalPresenterTelemetry.swift` is that file byte for byte. Its own header says "Pure Swift, no AppKit", which is what makes the tested half of this card runnable on Linux.
- Second file the card changes, **diff only, NOT_RUN on macOS**: `Sources/GorAVMetalPresenter/core/MetalPresenter.swift`, sha256 `a2adba08d6a6be7604cda329e3f9853c7403158e712386a7ccfceb64902b9edc`. It imports Metal and AppKit, so nothing in it can be compiled on the lab's host; the desk does not pretend otherwise.
- Row milestone: **M1** (the video rows this unblocks are M1/M2; the line itself is family-level).
- Not a LEDGER row. It is the caller card block 0205 B orders for the video family, and its LEDGER line is the one line the lab writes for it.

## What to build

In `MetalPresenterTelemetry.swift` (runnable, tested):

1. `public enum MetalPresenterLogLine` with `public static let prefix = "[gorav] present"` and

   `public static func line(uploads: Int, visibleUploads: Int, noPixels: Int, drawableNilPresents: Int, uploadRejections: Int, ticketRefusals: Int) -> String`

   producing exactly one line, single spaces, keys in that order:

   `[gorav] present uploads=<n> visible=<n> noPixels=<n> drawableNil=<n> uploadRejections=<n> ticketRefusals=<n>`

   No timestamp, no frame content, no file path, no identity: the log names the delivery, not the owner's material.

2. `public struct PresentLogCadence: Equatable, Sendable` with `public static let minimumInterval: Double = 1.0`, `public private(set) var lastEmittedPTS: Double?`, and

   `public mutating func line(atPTS pts: Double, uploads: Int, visibleUploads: Int, noPixels: Int, drawableNilPresents: Int, uploadRejections: Int, ticketRefusals: Int) -> String?`

   which emits when there is no previous line, when `pts - last >= minimumInterval`, or when `pts < last` (a backwards frame time is a seek, and the new position must be visible in the bundle). A non-finite `pts` emits nothing and changes no state. It stores the emitted pts only when it emits.

In `MetalPresenter.swift` (diff only, NOT_RUN on macOS):

3. Hold one `presentLogCadence` as presenter state, and in **both** `show(_:)` functions (`:1049` and `:1154`) after the outcome and the counters are settled, call the cadence once and emit the line when it is non-nil. Two sites, both named, so a reader can check that no third present path exists. `showOverlay` (`:1314`) is not a frame present and gets no line.

   **The sink is a decision this return must state, not one the card invents.** `GorAVCore` already carries `GorAVLogLines` and `GorAVLogSink`; the desk holds no `GorAVCore` source, so it cannot tell whether that API accepts a module-supplied line. Use it if it does. Use a plain `print` on stdout if it does not, because capture is a `dup2` of `STDOUT_FILENO` and `STDERR_FILENO` and a `print` is captured. **Never a second log type beside `GorAVLogLines`**, and never in a static initializer or anything else that can run before `startDirectCapture`. The README line must say which sink you used and why.

4. State in the README which of the two sites you touched and confirm the counter order: the line is formatted **after** the counters are updated, so a line never reports the state before the frame it describes.

## Tests

`files/PRESENTLOG-tests.swift` is a fragment with **13 top-level `check(...)` statements**, no loop, so the run must print **`ALL_CHECKS_PASS n=13`**. It touches no Metal, no AppKit, no window and no GPU: only the two pure types above.

   - V1 prefix is `[gorav] present `
   - V2 `uploads` carried
   - V3 `visibleUploads` carried
   - V4 `noPixels` carried
   - V5 `drawableNilPresents` carried
   - V6 `uploadRejections` carried
   - V7 `ticketRefusals` carried
   - V8 single-line invariant
   - V9 first frame emits
   - V10 no line inside the window
   - V11 line at the interval boundary
   - V12 seek re-opens the log
   - V13 formatting is deterministic

## Shape of the return

`packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, exit 1 on a zero-check green, distinct exit codes. The desk holds no Swift toolchain and compiled nothing here.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=13`, exit 0, module glob named file by file with each file's sha256.
- **Base run:** the same test against `files/base-MetalPresenterTelemetry.swift`. Expected red: the base has no `MetalPresenterLogLine` and no `PresentLogCadence`, so the red names both.
- The two `show` sites' diff, marked **NOT_RUN on macOS**, with the import line quoted as the reason.
- One README line for `CALLER-video`: the row id, the product sha, the run's count, and the two present sites named.
- The gor stdout question is **not** this card's: the gor lane's `gor_direct.log` already shows `print` output reaching the diag bundle, and ops is settling only whether the vendored shell runs in-process. No sink change and no REVISE here.

LIGHT: no macOS run. Secret scan per the standing line.
