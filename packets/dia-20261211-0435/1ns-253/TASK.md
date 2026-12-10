# 1ns-253 v3 `CALLER-video`: the presenter's `[gorav]` line, one per event, through `GorAVLogSink`

**v3 supersedes v1 and v2, and it is cut against the real sink API**: `returns/in2-141/new-files/Sources/GorAVCore/GorAVLogSink.swift` in the desk's own archive defines `public typealias GorAVLogSink = @Sendable (String) -> Void`, with `gorAVDefaultLogSink` as the one place a line reaches stdout. v1 printed, v2 printed; the desk found the API in its own returns after cutting them.

**v2 superseded v1** because v1 printed one line per second of frame time, which is per-frame work by another name, and block dia-20261211-0210-add B rules that out: the line is one per event, through `GorAVLogSink`, never per frame. v1's files are replaced rather than kept, because a card is one instruction and two versions in one directory is how a lab runs the wrong one.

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

The three rules from block dia-20261211-0210-add B, which this card obeys in full:

1. the prefix is `[gorav] present `;
2. **one line per event** (`open`, `load`, `refuse`, `error`), never per frame;
3. emitted **through `GorAVLogSink` only**, with no `print` and no `os_log` path added.

In `MetalPresenterTelemetry.swift` (runnable, tested):

1. `public enum MetalPresenterLogEvent: Equatable, Sendable` with exactly four cases: `open(session: UInt64, generation: UInt64)`, `load(drawableWidth: Int, drawableHeight: Int)`, `refuse(reason: String)`, `error(kind: String)`.

2. `public enum MetalPresenterLogLine` with `public static let prefix = "[gorav] present"` and `public static func line(for event: MetalPresenterLogEvent?) -> String?`, producing exactly:

   - `[gorav] present open session=<n> gen=<n>`
   - `[gorav] present load drawable=<w>x<h>`
   - `[gorav] present refuse reason=<refusal case>`
   - `[gorav] present error kind=<error case>`

   and **`nil` for a nil event**, which is how "never per frame" is enforced by the type rather than by discipline. No timestamp, no counters, no frame content: the line names the event, not a telemetry dump.

In `MetalPresenter.swift` (the wiring):

3. `public static func emit(_ event: MetalPresenterLogEvent, to sink: GorAVLogSink?)` that calls the sink with exactly `line(for:)` and does nothing when the sink is nil. The presenter holds `public var logSink: GorAVLogSink?` (nil by default, the in2-141 shape: nil is silent and the host sets `gorAVDefaultLogSink`), and emits at four sites where it already knows the event: presenter creation (`open`), the first successfully presented frame of a session (`load`, with the drawable size it landed on), a typed refusal (`refuse`), a presentation failure (`error`). No line for any other frame. Two `show(_:)` paths exist (`:1049` and `:1154`); the return says where each site sits. No print in this module: the only print in the chain is inside `gorAVDefaultLogSink` in `GorAVCore`.

4. **No dependency addition is needed here**, and that is a checked statement rather than a guess: `grep -rl 'import GorAVCore' Sources/GorAVMetalPresenter/ | wc -l` prints `4`. If `GorAVLogSink` is not reachable from those imports, that is a REVISE with the reason, not a fallback to `print`.

5. **The line must sit on the playback path**, never in a static initializer: anything emitted before `startDirectCapture` (the `dup2` at `Controller/Session.swift:143-181`) is not captured.

## Tests

`files/PRESENTLOG-tests.swift` is a fragment with **13 top-level `check(...)` statements**, no loop, so the run must print **`ALL_CHECKS_PASS n=13`**. It asserts the exact text of all four events, drives a capturing `GorAVLogSink` to prove the sink receives the formatter strings in order, proves a nil sink is silent, and drives the 14400-tick fixture through that sink.

**The fixture and where it comes from:** a 600-second window at 24 fps, 14400 frame ticks with **4 events** among them, defined in the test file itself. There is no video fixture in the bridge for this module, and the card does not pretend one exists: the fixture proves the emission rule, that a ten-minute frame stream produces four lines and nothing for the 14396 frames without an event.

   - V1 to V4 exact text for `open`, `load`, `refuse`, `error`
   - V5 the prefix on every event
   - V6 single-line invariant
   - V7 the line names the event, not a counter dump
   - V8 the sink receives the formatter strings in order, unchanged
   - V9 a nil sink emits nothing
   - V10 four lines for four events across 14400 frames
   - V11 fewer than 50 lines over the 600-second window
   - V12 no line for a frame with no event
   - V13 deterministic formatting

## Shape of the return

`packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, exit 1 on a zero-check green, distinct exit codes. The desk holds no Swift toolchain and compiled nothing here.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=13`, exit 0, module glob named file by file with each file's sha256.
- **Base run:** the same test against `files/base-MetalPresenterTelemetry.swift`. Expected red: the base has no `MetalPresenterLogEvent` and no `MetalPresenterLogLine`, so the red names both.
- The four event sites shown as a diff, with the `GorAVLogSink` call quoted exactly as it appears in `GorAVCore`, and a statement that no frame path emits a line and that no `print` was added.
- One README line for `CALLER-video`: the row id, the product sha, the run's count, and the two present sites named.
- The gor stdout question is **not** this card's: the gor lane's `gor_direct.log` already shows `print` output reaching the diag bundle, and ops is settling only whether the vendored shell runs in-process. No sink change and no REVISE here.

LIGHT: no macOS run. Secret scan per the standing line.

## Why fifty lines, as arithmetic rather than taste

`[gorav]` stdout lands in `gor_direct.log` at the root of the owner's diag bundle, through the `dup2` at `Controller/Session.swift:143-181` plus `build.sh:3248`. That file has a **10 MB cap**, and the collector keeps its head and tail with a `TRUNCATED` note instead of rotating. At the bundle's own rate a ten-minute window already lands at about 10.2 MB, so the file reaches its cap on a normal session.

That is what the under-fifty assertion is for here too: a presenter is the module most likely to emit per frame, and this is the assertion that keeps its lines inside a file that may be cut in the middle. The 14400-tick fixture is scripted for the same reason.

## What the archive search found before this card was cut (rule 24)

`grep -rl 'GorAVLogSink' returns/ | wc -l` -> `45`, five of them the sink file itself, and `returns/in2-141/new-files/Sources/GorAVCore/GorAVLogSink.swift` defines `public typealias GorAVLogSink = @Sendable (String) -> Void` with `gorAVDefaultLogSink` as the single stdout path. This module already imports `GorAVCore` in four files, so the sink is reachable without a dependency change; the card's `logSink` property follows in2-141's wiring, nil by default with the host setting the default sink.
