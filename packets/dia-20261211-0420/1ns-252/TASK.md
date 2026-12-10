# 1ns-252 v3 `CALLER-subtitles`: the module's `[gorav]` line, one per event, through `GorAVLogSink`

**v3 supersedes v1 and v2 in this same packet, and it is cut against the real sink API rather than against a description of one.** `returns/in2-141/new-files/Sources/GorAVCore/GorAVLogSink.swift` sits in the desk's own archive: `public typealias GorAVLogSink = @Sendable (String) -> Void`, and `gorAVDefaultLogSink` is the single place a line reaches stdout. v1 printed and v2 printed; both were wrong the same way, and the desk found the API in its own returns only after cutting them.

**v2 superseded v1** because v1 built the line on `print` and emitted one per delivered batch, which is per-cue work wearing an event's name; block dia-20261211-0210-add B sets three rules a module's first card obeys and v1 broke two of them. v1's files are replaced rather than kept, because a card is one instruction and two versions in one directory is how a lab runs the wrong one.

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under architect block **dia-20261211-0205 B** (a module marked "not reached" gets its gor caller card before any further card on it) and block dia-20261211-0205 A (the product definition's third condition).

## Why this card exists before any other subtitle card

The desk's path map (`docs/bridge/GORAV-PATH-MAP.md`) records that **no gorav code path emits a log line at all**: `[gorav]` appears in none of the 136 files of the snapshot, and `Sources/GorAVSubtitles/` is 17 files with no `print`, no `os_log` and no `Logger`. The product definition requires the owner's diag bundle to show a `[gorav]` line from the code path during real playback, so until this card lands, no subtitle row can ever satisfy it, however correct the row is. This card is the precondition, not a row.

## Base pin

- Snapshot directory: `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71`.
- File cut from: `Sources/GorAVSubtitles/SubtitleCueDelivery.swift`, sha256 `8f8d3906f5affce5fbdff864be0ad8f6b54fc8de58e5d72363645b5687e2e779`. `files/base-SubtitleCueDelivery.swift` is that file byte for byte. It carries `SubtitleCueBatch` and `SubtitleCueProducer`, so the formatter lives beside the type whose shape it formats.
- Second file the card changes: `Sources/GorAVSubtitles/SubtitleSidecarSession.swift`, sha256 `4d773f099d4737c7918a9362c50f56c3ac656d158254ea1b50e808c688e7ca70`. `files/base-SubtitleSidecarSession.swift` is that file byte for byte. It has **five** `emit(batch)` sites (`:145` routeEmbedded, `:157` expireEmbedded, `:165` close, `:170` sampleLastTime, `:172` clearGeneration) and no funnel, which is why a per-site print would be five chances to miss one.
- Row milestone: **M1** (every subtitle row this card unblocks is M1 in the LEDGER).
- This card is not itself a LEDGER gate row. It is the caller card block 0205 B orders, and its LEDGER line is the one line the lab writes for it.

## What to build

The three rules from block dia-20261211-0210-add B, which this card obeys in full:

1. the prefix is `[gorav] subtitles `;
2. **one line per event** (`open`, `load`, `select`, `refuse`, `error`), never per frame and never per cue;
3. emitted **through `GorAVLogSink` only**, with no `print` and no `os_log` path added.

In `SubtitleCueDelivery.swift` (runnable, tested):

1. `public enum SubtitleLogEvent: Equatable, Sendable` with exactly five cases: `open(session: UInt64, generation: UInt64)`, `load(slot: SubtitleController.Slot, cues: Int)`, `select(slot: SubtitleController.Slot, selector: String)`, `refuse(slot: SubtitleController.Slot, reason: String)`, `error(slot: SubtitleController.Slot, kind: String)`.

2. `public enum SubtitleLogLine` with `public static let prefix = "[gorav] subtitles"` and `public static func line(for event: SubtitleLogEvent) -> String`, producing exactly:

   - `[gorav] subtitles open session=<n> gen=<n>`
   - `[gorav] subtitles load slot=<primary|secondary> cues=<n>`
   - `[gorav] subtitles select slot=<primary|secondary> selector=<selector>`
   - `[gorav] subtitles refuse slot=<primary|secondary> reason=<refusal case>`
   - `[gorav] subtitles error slot=<primary|secondary> kind=<error case>`

   A slot renders as `primary` or `secondary`, never as Swift's description. No timestamp, no path, no cue text, no cue identity: the line names the event, not the owner's programme.

In `SubtitleSidecarSession.swift` (the wiring):

3. `public static func emit(_ event: SubtitleLogEvent, to sink: GorAVLogSink?)` that calls the sink with exactly `line(for:)` and does nothing when the sink is nil. The session holds `public var logSink: GorAVLogSink?` (nil by default, the in2-141 shape: nil is silent, the host sets `gorAVDefaultLogSink`), and emits at the five points where it already knows the event happened: session open, a track load completing for a slot, a sidecar selection, a typed refusal, a load error. Not in `deliver`, not in `sampleLastTime`, not anywhere that runs per batch or per frame. No print in this module: the only print in the chain is inside `gorAVDefaultLogSink` in `GorAVCore`.

4. **The dependency is part of this card, not a note.** `grep -rl 'import GorAVCore' Sources/GorAVSubtitles/ | wc -l` prints `0` in the snapshot, so this module does not yet depend on `GorAVCore`. Add the dependency to the module's package manifest and the import in the file that emits, in this card. If `GorAVLogSink`'s published API cannot be reached from the module even then, that is a REVISE with the reason, not a fallback to `print`.

5. **The line must sit on the playback path**, never in a static initializer: anything emitted before `startDirectCapture` (the `dup2` at `Controller/Session.swift:143-181`) is not captured, so a line that fires at type-load time would give a green test and an empty bundle.

## Tests

`files/LOGLINE-tests.swift` is a fragment with **13 top-level `check(...)` statements**, no loop, so the run must print **`ALL_CHECKS_PASS n=13`**. It asserts the exact text of all five events, drives a capturing `GorAVLogSink` to prove the sink receives exactly the formatter strings in order, proves a nil sink is silent, and drives the fixture through that sink.

**The fixture and where it comes from:** a 600-second scripted event list, 15 entries of which **10 are events and 5 are silent ticks**, defined in the test file itself. It is not a media clip and the card does not pretend one exists: what it proves is the emission rule, that a ten-minute window produces one line per event and nothing at all for a tick, so the budget holds by construction rather than by hope.

   - S1 to S5 exact text for `open`, `load`, `select`, `refuse`, `error`
   - S6 the prefix on every event
   - S7 single-line invariant
   - S8 a slot renders by name, not as `Slot.primary`
   - S9 the sink receives the formatter strings in order, unchanged
   - S10 a nil sink emits nothing
   - S11 one line per event, ticks produce nothing
   - S12 fewer than 50 lines over the 600-second window
   - S13 deterministic formatting

## Shape of the return

`packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, exit 1 on a zero-check green, distinct exit codes. The desk holds no Swift toolchain and compiled nothing here.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=13`, exit 0, with the module glob named file by file and each file's sha256.
- **Base run:** the same test against `files/base-SubtitleCueDelivery.swift`. Expected red: the base has no `SubtitleLogEvent` and no `SubtitleLogLine`, so the red names both.
- Both runs' full output and exit codes pasted, and the sha256 of every file in the module glob in both runs.
- The five event sites shown as a diff, with the `GorAVLogSink` call quoted exactly as it appears in `GorAVCore`, a statement that no sixth site emits, and a statement that no `print` was added.
- One README line for `CALLER-subtitles`: the row id, the product shas, the run's count, and the gor stdout question answered as "carried to the desk" rather than assumed.

LIGHT: no macOS run. Secret scan per the standing line.

## Why fifty lines, as arithmetic rather than taste

`[gorav]` stdout lands in `gor_direct.log` at the root of the owner's diag bundle, through the `dup2` at `Controller/Session.swift:143-181` plus `build.sh:3248`. That file has a **10 MB cap**, and the collector keeps its head and tail with a `TRUNCATED` note instead of rotating. At the bundle's own rate a ten-minute window already lands at about 10.2 MB, so the file reaches its cap on a normal session.

That is what the under-fifty assertion is for: it is not a style preference, it is what keeps this module's lines inside a file that may be cut in the middle. And it is also why the fixture is a scripted event list and not a clip: a scripted list is the only kind of ten-minute window whose line count can be asserted at all.

## What the archive search found before this card was cut (rule 24)

`grep -rl 'GorAVLogSink' returns/ | wc -l` -> `45`, five of them the sink file itself. The one that matters is `returns/in2-141/new-files/Sources/GorAVCore/GorAVLogSink.swift`: `public typealias GorAVLogSink = @Sendable (String) -> Void`, and `public let gorAVDefaultLogSink: GorAVLogSink = { line in print(line) }`. The session's `logSink` property is modelled on in2-141's own wiring (`public var logSink: GorAVLogSink?`, nil by default, host sets the default sink), and its test's capturing-closure shape is the one this card's tests use.
