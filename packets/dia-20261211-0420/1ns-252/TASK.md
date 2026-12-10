# 1ns-252 `CALLER-subtitles`: the module's `[gorav]` log line, and the funnel that guarantees it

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

In `SubtitleCueDelivery.swift`:

1. `public enum SubtitleLogLine` with `public static let prefix = "[gorav] subtitles"` and `public static func lines(for batch: SubtitleCueBatch) -> [String]` returning **exactly one** line, in this shape, spaces single, keys in this order:

   `[gorav] subtitles session=<session> gen=<generation> seq=<sequence> reset=<0|1> closed=<0|1> events=<events.count>`

   - `reset` and `closed` render as the digits `0`/`1`, so a grep is exact and no reader has to know Swift's Bool description.
   - No timestamp, no file path, no cue text and no cue identity: the log names the delivery, not the owner's content. A cue's text in a log line would be the owner's programme in a support bundle.
   - Exactly one line per batch, always, including an empty batch (`events=0`), so a missing line is evidence of a missing delivery rather than of an empty one.

In `SubtitleSidecarSession.swift`:

2. `private func deliver(_ batch: SubtitleCueBatch)` that prints every line from `SubtitleLogLine.lines(for: batch)` and then calls `emit(batch)`. All five existing `emit(batch)` call sites go through `deliver`, so one batch cannot produce two lines and no delivery can bypass the line. No other behaviour changes: the emit closure, the ordering and the guards stay as they are.

3. The gor side, which the lab does not run, and which is now narrowed by evidence rather than left open: the owner's `gor_direct.log` carries `[VB][next]` lines produced by a plain `print` in gor's own code (`Style.swift:1498-1502`), and the gor lane parsed 1812 windows out of that log tonight, so **stdout of the gor process does reach the diag bundle**. What remains is only whether the vendored shell runs inside that process; block dia-20261211-0205 states that gor links `GorAVEmbeddedShell` and `GorAVCore`, and if they are linked in, their `print` lands on the same stdout. Ops is checking the two things that settle it: the redirect line that produces `gor_direct.log`, and whether the shell is a library or a child process. That answer has since arrived and it is settled: `gor_direct.log` is a `dup2` of `STDOUT_FILENO` and `STDERR_FILENO` set up at `Controller/Session.swift:143-181`, and the vendored shell runs **in-process**, so a `print` from this module is captured. **Do not change the sink.**

4. **One condition, and it is the reason a static initializer would fail:** the line must sit on the playback path, never in a static initializer or any other code that can run before `startDirectCapture`. Anything printed before that `dup2` is set up is not captured, so a line that fires at type-load time would produce a green test and an empty bundle.

5. **No second log mechanism.** `GorAVCore` already carries `GorAVLogLines` and `GorAVLogSink` and prints `[gorav] open/decode/present`, and gor links it. This card's line is a module line on the same stdout, not a new sink: do not add a log type that duplicates `GorAVLogSink`, and if the return needs one, say so as a REVISE rather than building it. The wiring site named by the card (`Sources/gor/Engine/GorAVPlayerHost.swift`) is **withdrawn**: ops verified against the delivery tree that this path does not exist and there is no `Sources/gor/Engine/` directory. The card therefore names no gor file, and the reach statement rests on the shell being in-process, which ops has established.

## Tests

`files/LOGLINE-tests.swift` is a fragment with **14 top-level `check(...)` statements**, no loop, so the run must print **`ALL_CHECKS_PASS n=14`**.

   - L1 one line per batch
   - L2 prefix is `[gorav] subtitles `
   - L3 session carried
   - L4 generation carried
   - L5 sequence carried
   - L6 `reset=false` renders `0`
   - L7 `reset=true` renders `1`
   - L8 `closed=false` renders `0`
   - L9 `closed=true` renders `1`
   - L10 empty batch reports `events=0`
   - L11 three events report `events=3`
   - L12 single-line invariant, no newline inside the line
   - L13 a sequence difference is visible in the line
   - L14 formatting is deterministic

## Shape of the return

`packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, exit 1 on a zero-check green, distinct exit codes. The desk holds no Swift toolchain and compiled nothing here.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=14`, exit 0, with the module glob named file by file and each file's sha256.
- **Base run:** the same test against `files/base-SubtitleCueDelivery.swift`. Expected red: the base has no `SubtitleLogLine`, so the red names it as the absent symbol.
- Both runs' full output and exit codes pasted, and the sha256 of every file in the module glob in both runs.
- The five `emit` sites replaced by `deliver`, shown as a diff, and a statement that no sixth emit path exists.
- One README line for `CALLER-subtitles`: the row id, the product shas, the run's count, and the gor stdout question answered as "carried to the desk" rather than assumed.

LIGHT: no macOS run. Secret scan per the standing line.
