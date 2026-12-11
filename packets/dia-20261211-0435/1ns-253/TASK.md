# 1ns-253 v4 `CALLER-video`: the presenter's `[gorav]` line, one per event, through `GorAVLogSink`, printing by default

**v4 supersedes v3 in this same packet, and the change is one line of behaviour: the sink now defaults to the printing default sink instead of to `nil`.** v3's shape was `public var logSink: GorAVLogSink?` with a nil default, waiting for the host to inject `gorAVDefaultLogSink`. The host does not inject anything: ops searched the gor application and found no reference to `GorAVLogSink`, `GorAVLogLines` or `logSink` in its source at all (block dia-20261211-0215-add A). A v3-shaped card can go green, compile, pass every test, and leave the owner's bundle with an empty channel. v4 makes the module print whether or not anyone injects, and the tests have to prove both halves.

**v3 superseded v1 and v2** by cutting the card against the real sink API. v1 printed one line per second of frame time, which is per-frame work by another name; v2 printed. Only this file and the test file in this directory are the card; earlier versions are replaced rather than kept, because a card is one instruction and two versions in one directory is how a lab runs the wrong one.

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under architect block **dia-20261211-0205 B**, following 1ns-252 for the subtitle module. Amended under block **dia-20261211-0215-add A**.

## Why this card, and why the presenter prints its own line

The path map (`docs/bridge/GORAV-PATH-MAP.md`) records the corrected finding: the `[gorav]` channel exists (`GorAVCore` carries `GorAVLogLines` and `GorAVLogSink` and prints `[gorav] open/decode/present`, gor links it, capture is a `dup2` of stdout and stderr at `Controller/Session.swift:143-181`), but **no module emits its own line**, so no video row can satisfy the product definition's third condition today. This module is one step further along than the subtitle module and the reason matters: `MetalPresenter.presentHeartbeatLine(now:)` at `MetalPresenter.swift:1447` already builds a heartbeat line, its own comment says "the shell heartbeat, which calls this once per beat", and **nothing in the 136 files calls it**. The producer exists and has no caller, which is exactly why the owner's diag bundle shows nothing from the video path.

So this card does not add a caller for the heartbeat; it gives the presenter a line it prints itself, on a cadence derived from frame time it already receives. That way reach does not depend on a shell call that does not exist, and the line cannot flood a support bundle at 60 fps.

## The two facts that shape the change, each with its command

1. **The default sink is Swift `print`, so it lands on stdout, and stdout is what the shell redirects.** `returns/in2-141/new-files/Sources/GorAVCore/GorAVLogSink.swift:12` (sha256 `02b300edb5eb70b25311bf1a37f00af861c4fc07976cf239766b2809cfcefd2e`, the desk's archived copy) declares `public let gorAVDefaultLogSink: GorAVLogSink = { line in print(line) }`. No `FileHandle`, `fputs`, `os_log` or `Logger` is in the chain, so nothing has to be added: `print` reaches stdout and the `dup2` carries it into `gor_direct.log`. Do not add a writer.

2. **On the gor side the channel is `print`, not the sink, so the module has to print without anyone injecting a sink.** Inherited from ops against the delivered tree at `50095c2c26` (rule 28): `cd archive/gor && grep -rn 'GorAVLogSink\|GorAVLogLines\|logSink' Sources/gor | wc -l` returns `0`, and `Sources/gor/Playback/Gorav.swift` **is** in that tree, so the zero means gor never touches the sink rather than that the file is missing. The same three tokens appear `73` times across `archive/gor` and every one of them is outside `Sources/gor`: `Packages/gorav` (13 files), `Tests/GorAVLogLines`, `architecture/*.tsv`. What gor does instead is write its own engine lines straight to stdout with `print()`, at `Sources/gor/Playback/Gorav.swift:480`, `:489`, `:497`, `:517`, `:908`, `:914`, `:1037` and `:1365`. So both halves of this channel are `print` on stdout, carried by the same `dup2`, and the only difference is who owns the sink: the module's own default sink on the gorav side, `print` on gor's side.

   The desk's own check of those tokens cannot carry this and says so (rule 28): `grep -rn 'GorAVLogSink\|GorAVLogLines\|logSink' snapshots/LATEST/archive/gor/Sources/gor | wc -l` prints `0`, and `find snapshots -name Gorav.swift` prints nothing, so the desk's snapshot does not hold the files ops counted. Ops's numbers are the evidence; the desk's zeros are consistent with them and no more.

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

2. `public enum MetalPresenterLogLine` with `public static let prefix = "[gorav] present"`, `public static func line(for event: MetalPresenterLogEvent?) -> String?`, and `public static let defaultSink: GorAVLogSink` set to the `GorAVCore` default sink **as the tree you compile against declares it**:

   - the archived declaration is a top-level constant, `public let gorAVDefaultLogSink: GorAVLogSink = { line in print(line) }`, so `defaultSink` is `gorAVDefaultLogSink`;
   - some trees in the desk's packets call the same sink as a static member, `GorAVLogLines.defaultSink(...)` (`GorAVEmbeddedSession.swift:1054`, `:1480` in the in2-168 files), so if your `GorAVCore` declares it that way, use that spelling;
   - **whichever you use, the return quotes the declaration line and the sha256 of the `GorAVCore` file it came from.** The desk has two spellings in its archive and will not guess which one your tree has.

   The formatter produces exactly:

   - `[gorav] present open session=<n> gen=<n>`
   - `[gorav] present load drawable=<w>x<h>`
   - `[gorav] present refuse reason=<refusal case>`
   - `[gorav] present error kind=<error case>`

   and **`nil` for a nil event**, which is how "never per frame" is enforced by the type rather than by discipline. No timestamp, no counters, no frame content: the line names the event, not a telemetry dump.

In `MetalPresenter.swift` (the wiring):

3. `public static func emit(_ event: MetalPresenterLogEvent, to sink: GorAVLogSink?)` that calls the sink with exactly `line(for:)` and does nothing when the sink is nil, **and** the presenter holds `public var logSink: GorAVLogSink = MetalPresenterLogLine.defaultSink`. The property's default prints; a host that wants quiet or a test that wants to capture replaces it. This is the v3 defect corrected: a `nil` default plus a host that never injects is a channel that emits into nothing.

   Emit at four sites where the presenter already knows the event: presenter creation (`open`), the first successfully presented frame of a session (`load`, with the drawable size it landed on), a typed refusal (`refuse`), a presentation failure (`error`). No line for any other frame. Two `show(_:)` paths exist (`:1049` and `:1154`); the return says where each site sits. No print in this module: the only print in the chain is inside the `GorAVCore` default sink.

4. **No dependency addition is needed here**, and that is a checked statement rather than a guess: `grep -rl 'import GorAVCore' Sources/GorAVMetalPresenter/ | wc -l` prints `4`. If the default sink is not reachable from those imports, that is a REVISE with the reason, not a fallback to `print`.

5. **The line must sit on the playback path**, never in a static initializer: anything emitted before `startDirectCapture` (the `dup2` at `Controller/Session.swift:143-181`) is not captured.

## Tests, and the two halves the acceptance needs

`files/PRESENTLOG-tests.swift` is a fragment with **15 top-level `check(...)` statements**, no loop, so the run must print **`ALL_CHECKS_PASS n=15`**. It asserts the exact text of all four events, drives a capturing `GorAVLogSink` to prove the sink receives the formatter strings in order, drives the 14400-tick fixture through that sink, and then runs the two halves inside a `dup2` capture, the same mechanism the shell uses.

   - V1 to V4 exact text for `open`, `load`, `refuse`, `error`
   - V5 the prefix on every event
   - V6 single-line invariant
   - V7 the line names the event, not a counter dump
   - V8 the sink receives the formatter strings in order, unchanged
   - V9 a nil sink emits nothing, and nothing reaches the captured file either
   - V10 four lines for four events across 14400 frames
   - V11 fewer than 50 lines over the ten-minute window
   - V12 no line for a frame with no event
   - V13 deterministic formatting
   - **V14 half one: with nothing injected, the module's own default sink puts the line in the file fd 1 points at** (`captureStdout` opens a file, `dup2`s it onto fd 1, emits through `MetalPresenterLogLine.defaultSink`, and asserts the file holds exactly the expected line and nothing else)
   - **V15 half two: with a sink supplied that drops the line, that file stays empty** (`{ _ in }` as the sink, and the capture must be empty)

The two halves are what make this a channel test rather than a formatter test. V14 fails if the default is nil, silent, or never wired; V15 fails if the emitter ignores its sink parameter and prints on its own.

**The fixture and where it comes from:** a 600-second window at 24 fps, 14400 frame ticks with **4 events** among them, defined in the test file itself. There is no video fixture in the bridge for this module, and the card does not pretend one exists: the fixture proves the emission rule, that a ten-minute frame stream produces four lines and nothing for the 14396 frames without an event.

## Shape of the return

`packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, exit 1 on a zero-check green, distinct exit codes. The desk holds no Swift toolchain and compiled nothing here.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=15`, exit 0, with the module glob named file by file and each file's sha256.
- **Base run:** the same test against `files/base-MetalPresenterTelemetry.swift`. Expected red: the base has no `MetalPresenterLogEvent`, no `MetalPresenterLogLine` and no `defaultSink`, so the red names all three.
- Both runs' full output and exit codes pasted, and the sha256 of every file in the module glob in both runs.
- The four event sites shown as a diff, with the `GorAVLogSink` call quoted exactly as it appears in your `GorAVCore`, **the declaration line and that file's sha256**, and a statement that no fifth site emits and no `print` was added.
- One line saying what `logSink`'s default is in the presenter and what happens when a host replaces it.
- One README line for `CALLER-video`: the row id, the product shas, the run's count, and the gor stdout question answered as "carried to the desk" rather than assumed.

LIGHT: no macOS run. Secret scan per the standing line.

## Why fifty lines, as arithmetic rather than taste

`[gorav]` stdout lands in `gor_direct.log` at the root of the owner's diag bundle, through the `dup2` at `Controller/Session.swift:143-181` plus `build.sh:3248`. That file has a **10 MB cap**, and the collector keeps its head and tail with a `TRUNCATED` note instead of rotating. At the bundle's own rate a ten-minute window already lands at about 10.2 MB, so the file reaches its cap on a normal session.

Two consequences, and the second is new in v4:

- the under-fifty assertion keeps this module's lines inside a file that may be cut in the middle;
- **the acceptance also requires that the bundle file shows no `TRUNCATED` marker.** A run whose bundle was cut proves the line may exist, not that it survived. If the marker is there, the card is not done, and the report says so instead of quoting a line that may have been in the part that was dropped.

## What the archive search found before this card was cut (rule 24)

`grep -rl 'GorAVLogSink' returns/ | wc -l` -> `45`, five of them the sink file itself, and `returns/in2-141/new-files/Sources/GorAVCore/GorAVLogSink.swift` defines `public typealias GorAVLogSink = @Sendable (String) -> Void` with `gorAVDefaultLogSink` as the single stdout path. This module already imports `GorAVCore` in four files, so the sink is reachable without a dependency change. The presenter's `logSink` follows in2-141's wiring with one deliberate difference: in2-141 defaults it to nil and lets the host set the default sink, and v4 defaults it to the default sink because gor is not a host that sets it.

## v5 re-cut, round 217: one ambiguous call, and the products are in the packet

v4 did not compile, and the defect was in the return's own telemetry file rather than in the card or the environment: `MetalPresenterTelemetry.swift:169` reports `ambiguous use of 'line(for:)'`, because the non-optional overload and the optional overload that contains the call are both applicable to a non-optional event, the optional one by implicit promotion.

`files/MetalPresenterTelemetry.swift` sha256 `2f375220704c714eb15284c6bd67794de9c61ac60e51f8e608066a806342777e` is that file with the call made unambiguous and nothing else changed: the call is bound to a `String` first, which names the overload it is meant to reach. **It reaches the non-optional `line(for:)`**, because a nil event is already handled by the `guard` above it and a present event's line is a `String`; the optional overload would only wrap that `String` in a second `Optional`. No overload is added, and the two are no longer equally applicable at that call.

`files/MetalPresenter.swift` sha256 `071135d1e92e96fac81091bb3afb4932b9a9d7177b97bb69a80804f764120eea` is the wiring product as returned, unchanged.

Your v5 return is the counting runner plus its `SHA256SUMS` against these two products: `ALL_CHECKS_PASS n=15`, exit 0, and the base run red at `PRESENTLOG-tests.swift:53` on `cannot find 'MetalPresenterLogLine'`.
