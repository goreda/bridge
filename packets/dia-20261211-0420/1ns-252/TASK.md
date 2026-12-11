# 1ns-252 v5 `CALLER-subtitles`: the module's `[gorav]` line, one per event, through `GorAVLogSink`, printing by default

**v5 supersedes v4 in this same packet, on the lab's REQUEST G1263 (2026-12-11 06:21) and the desk's answer of 06:45 in `returns/DESK-ANSWER-1NS-G1263.md`. Two changes, both desk-side decisions: (a) the root manifest edit is neither the lab's nor the owner's: the lab ships no root `Package.swift` and returns the manifest diff as a NOT_RUN diff, the **push seat** applies that diff on a lane branch the way every other gor change lands, and the owner's part is only running the build afterwards; (b) the `select` event's selector is a closed enum, never a `String`, so free text cannot reach the owner's bundle. Everything else in v4 stands.**

**v4 supersedes v3 in this same packet, and the change is one line of behaviour: the sink now defaults to the printing default sink instead of to `nil`.** v3's shape was `public var logSink: GorAVLogSink?` with a nil default, waiting for the host to inject `gorAVDefaultLogSink`. The host does not inject anything: ops searched the gor application and found no reference to `GorAVLogSink`, `GorAVLogLines` or `logSink` in its source at all (block dia-20261211-0215-add A). So a v3-shaped card could go green, compile, pass every test, and put an empty channel in the owner's bundle: a number that is true and a conclusion that is false. v4 makes the module print whether or not anyone injects, and the tests now have to prove both halves.

**v3 superseded v1 and v2** by cutting the card against the real sink API rather than a description of one, and v1 and v2 are withdrawn: v1 printed, v2 printed. Only this file and the test file in this directory are the card; earlier versions are replaced rather than kept, because a card is one instruction and two versions in one directory is how a lab runs the wrong one.

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under architect block **dia-20261211-0205 B** (a module marked "not reached" gets its gor caller card before any further card on it) and block dia-20261211-0205 A (the product definition's third condition). Amended under block **dia-20261211-0215-add A**.

## Why this card exists before any other subtitle card

The desk's path map (`docs/bridge/GORAV-PATH-MAP.md`) records that **no gorav code path emits a log line at all**: `[gorav]` appears in none of the 136 files of the snapshot, and `Sources/GorAVSubtitles/` is 17 files with no `print`, no `os_log` and no `Logger`. The product definition requires the owner's diag bundle to show a `[gorav]` line from the code path during real playback, so until this card lands, no subtitle row can ever satisfy it, however correct the row is. This card is the precondition, not a row.

## The two facts that shape the change, each with its command

1. **The default sink is Swift `print`, so it lands on stdout, and stdout is what the shell redirects.** `returns/in2-141/new-files/Sources/GorAVCore/GorAVLogSink.swift:12` (sha256 `02b300edb5eb70b25311bf1a37f00af861c4fc07976cf239766b2809cfcefd2e`, the desk's archived copy) declares `public let gorAVDefaultLogSink: GorAVLogSink = { line in print(line) }`. The same file's header says the name is the lab's choice. There is **no** `FileHandle`, `fputs`, `os_log` or `Logger` in the chain, so nothing else has to be added: `print` reaches stdout and the shell's `dup2` at `Controller/Session.swift:143-181` carries stdout into `gor_direct.log`. Do not add a writer.

2. **On the gor side the channel is `print`, not the sink, so the module has to print without anyone injecting a sink.** Inherited from ops against the delivered tree at `50095c2c26` (rule 28): `cd archive/gor && grep -rn 'GorAVLogSink\|GorAVLogLines\|logSink' Sources/gor | wc -l` returns `0`, and `Sources/gor/Playback/Gorav.swift` **is** in that tree, so the zero means gor never touches the sink rather than that the file is missing. The same three tokens appear `73` times across `archive/gor` and every one of them is outside `Sources/gor`: `Packages/gorav` (13 files), `Tests/GorAVLogLines`, `architecture/*.tsv`. What gor does instead is write its own engine lines straight to stdout with `print()`, at `Sources/gor/Playback/Gorav.swift:480`, `:489`, `:497`, `:517`, `:908`, `:914`, `:1037` and `:1365`. So both halves of this channel are `print` on stdout, carried by the same `dup2`, and the only difference is who owns the sink: the module's own default sink on the gorav side, `print` on gor's side.

   The desk's own check of those tokens cannot carry this and says so (rule 28): `grep -rn 'GorAVLogSink\|GorAVLogLines\|logSink' snapshots/LATEST/archive/gor/Sources/gor | wc -l` prints `0`, and `find snapshots -name Gorav.swift` prints nothing, so the desk's snapshot does not hold the files ops counted. Ops's numbers are the evidence; the desk's zeros are consistent with them and no more.

Callers of the sink on gorav main `0c01c0c7`, for reference only: `GorAVEmbeddedSession.swift:1054` and `:1480`, `ShellFrameSource.swift:215` and `:452`, plus the tests. None of them is in this module, and none of them prints anything this module needs.

## Base pin

- Snapshot directory: `snapshots/main-bytes/gorav-0c01c0c7/`, gorav main `0c01c0c7036db3feaa9ea3bb3c93eb15f7806e71`.
- File cut from: `Sources/GorAVSubtitles/SubtitleCueDelivery.swift`, sha256 `8f8d3906f5affce5fbdff864be0ad8f6b54fc8de58e5d72363645b5687e2e779`. `files/base-SubtitleCueDelivery.swift` is that file byte for byte. It carries `SubtitleCueBatch` and `SubtitleCueProducer`, so the formatter lives beside the type whose shape it formats.
- Second file the card changes: `Sources/GorAVSubtitles/SubtitleSidecarSession.swift`, sha256 `4d773f099d4737c7918a9362c50f56c3ac656d158254ea1b50e808c688e7ca70`. `files/base-SubtitleSidecarSession.swift` is that file byte for byte. It has **five** `emit(batch)` sites (`:145` routeEmbedded, `:157` expireEmbedded, `:165` close, `:170` sampleLastTime, `:172` clearGeneration`) and no funnel, which is why a per-site print would be five chances to miss one.
- Row milestone: **M1** (every subtitle row this card unblocks is M1 in the LEDGER).
- This card is not itself a LEDGER gate row. It is the caller card block 0205 B orders, and its LEDGER line is the one line the lab writes for it.

## What to build

The three rules from block dia-20261211-0210-add B, which this card obeys in full:

1. the prefix is `[gorav] subtitles `;
2. **one line per event** (`open`, `load`, `select`, `refuse`, `error`), never per frame and never per cue;
3. emitted **through `GorAVLogSink` only**, with no `print` and no `os_log` path added.

In `SubtitleCueDelivery.swift` (runnable, tested):

1. `public enum SubtitleLogEvent: Equatable, Sendable` with exactly five cases: `open(session: UInt64, generation: UInt64)`, `load(slot: SubtitleController.Slot, cues: Int)`, `select(slot: SubtitleController.Slot, selector: SubtitleLogSelector)`, `refuse(slot: SubtitleController.Slot, reason: String)`, `error(slot: SubtitleController.Slot, kind: String)`.

   v5 adds the selector type, and it is a closed set, not a string:

       public enum SubtitleLogSelector: String, Equatable, Sendable {
           case embedded, sidecar, noExactSidecar, refused, unrecognised
       }

   The set is the module's own selection vocabulary minus everything that carries content. `SubtitleSidecarSelection` (`SubtitleSidecarSession.swift:7-11`) distinguishes `.selected(path:slot:)`, `.noExactSidecar` and `.refused(SubtitleSidecarRefusal)`, and `.selected` carries a **path**, so the mapping keeps the kind and drops the path: `.selected` renders `sidecar`, `.noExactSidecar` renders `noExactSidecar`, `.refused` renders `refused`. An embedded track renders `embedded`. A caller holding free text maps it to `.unrecognised`, and the emitter has no `String` selector parameter to receive it with.

2. `public enum SubtitleLogLine` with `public static let prefix = "[gorav] subtitles"`, `public static func line(for event: SubtitleLogEvent) -> String`, and `public static let defaultSink: GorAVLogSink` set to the `GorAVCore` default sink **as the tree you compile against declares it**:

   - the archived declaration is a top-level constant, `public let gorAVDefaultLogSink: GorAVLogSink = { line in print(line) }`, so `defaultSink` is `gorAVDefaultLogSink`;
   - some trees in the desk's packets call the same sink as a static member, `GorAVLogLines.defaultSink(...)` (`GorAVEmbeddedSession.swift:1054`, `:1480` in the in2-168 files), so if your `GorAVCore` declares it that way, use that spelling;
   - **whichever you use, the return quotes the declaration line and the sha256 of the `GorAVCore` file it came from.** The desk has two spellings in its archive and will not guess which one your tree has.

   The formatter produces exactly:

   - `[gorav] subtitles open session=<n> gen=<n>`
   - `[gorav] subtitles load slot=<primary|secondary> cues=<n>`
   - `[gorav] subtitles select slot=<primary|secondary> selector=<token>`, where `<token>` is one of the five `SubtitleLogSelector` raw values and never a caller's string
   - `[gorav] subtitles refuse slot=<primary|secondary> reason=<refusal case>`
   - `[gorav] subtitles error slot=<primary|secondary> kind=<error case>`

   A slot renders as `primary` or `secondary`, never as Swift's description. No timestamp, no path, no cue text, no cue identity: the line names the event, not the owner's programme.

In `SubtitleSidecarSession.swift` (the wiring):

3. `public static func emit(_ event: SubtitleLogEvent, to sink: GorAVLogSink?)` that calls the sink with exactly `line(for:)` and does nothing when the sink is nil, **and** the session holds `public var logSink: GorAVLogSink = SubtitleLogLine.defaultSink`. The property's default prints; a host that wants quiet or a test that wants to capture replaces it. This is the v3 defect corrected: with a `nil` default and a host that never injects, the module emits into nothing and the bundle stays empty.

   Emit at the five points where the session already knows the event happened: session open, a track load completing for a slot, a sidecar selection, a typed refusal, a load error. Not in `deliver`, not in `sampleLastTime`, not anywhere that runs per batch or per frame. No print in this module: the only print in the chain is inside the `GorAVCore` default sink.

4. **The dependency is part of this card, but the root manifest is not the lab's to ship.** `grep -rl 'import GorAVCore' Sources/GorAVSubtitles/ | wc -l` prints `0` in the snapshot, so this module does not yet depend on `GorAVCore`. v5 splits the work: the lab adds the `import GorAVCore` line in the file that emits, and returns the exact root-manifest diff it would apply as a **diff marked NOT_RUN**, naming the file and where the dependency belongs. The manifest diff itself is applied by the **push seat** on a lane branch, and the desk records that on the card and in `REACH.md`. The owner's part is running the build afterwards, not writing the manifest: a card the desk cuts does not hand him a code chore. The lab ships no root `Package.swift`. If the default sink's published API cannot be reached from the module even with the import, that is a REVISE with the reason, not a fallback to `print`.

5. **The line must sit on the playback path**, never in a static initializer: anything emitted before `startDirectCapture` (the `dup2` at `Controller/Session.swift:143-181`) is not captured, so a line that fires at type-load time would give a green test and an empty bundle.

## Tests, and the two halves the acceptance needs

`files/LOGLINE-tests.swift` is a fragment with **15 top-level `check(...)` statements**, no loop, so the run must print **`ALL_CHECKS_PASS n=15`**. It asserts the exact text of all five events, drives a capturing `GorAVLogSink` to prove the sink receives exactly the formatter strings in order, drives the fixture through that sink, and then runs the two halves inside a `dup2` capture, the same mechanism the shell uses.

   - S1 to S5 exact text for `open`, `load`, `select`, `refuse`, `error`; **S3 is the select check** and drives a `SubtitleLogSelector` case and asserts its token (v5's first wording said S5 here, which was the desk's mistake, flagged by the return G1265 and corrected in this line), and the count stays fifteen
   - S6 the prefix on every event
   - S7 single-line invariant
   - S8 a slot renders by name, not as `Slot.primary`
   - S9 the sink receives the formatter strings in order, unchanged
   - S10 a nil sink emits nothing, and nothing reaches the captured file either
   - S11 one line per event, ticks produce nothing
   - S12 fewer than 50 lines over the 600-second window
   - S13 deterministic formatting
   - **S14 half one: with nothing injected, the module's own default sink puts the line in the file fd 1 points at** (`captureStdout` opens a file, `dup2`s it onto fd 1, emits through `SubtitleLogLine.defaultSink`, and asserts the file holds exactly the expected line and nothing else)
   - **S15 half two: with a sink supplied that drops the line, that file stays empty** (`{ _ in }` as the sink, and the capture must be empty)

The two halves are what make this a channel test rather than a formatter test. S14 fails if the default is nil, silent, or never wired; S15 fails if the emitter ignores its sink parameter and prints on its own. A card whose test can fail on neither is not testing the channel, and v3's tests could fail on neither.

**The fixture and where it comes from:** a 600-second scripted event list, 15 entries of which **10 are events and 5 are silent ticks**, defined in the test file itself. It is not a media clip and the card does not pretend one exists: what it proves is the emission rule, that a ten-minute window produces one line per event and nothing at all for a tick, so the budget holds by construction rather than by hope.

## Shape of the return

`packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift` is the required shape: import, a `check` that counts, the assertions byte for byte, `ALL_CHECKS_PASS n=<passed>`, exit 1 on a zero-check green, distinct exit codes. The desk holds no Swift toolchain and compiled nothing here.

## Done means

- **Card run:** `ALL_CHECKS_PASS n=15`, exit 0, with the module glob named file by file and each file's sha256.
- **Base run:** the same test against `files/base-SubtitleCueDelivery.swift`. Expected red: the base has no `SubtitleLogEvent`, no `SubtitleLogLine` and no `defaultSink`, so the red names all three.
- Both runs' full output and exit codes pasted, and the sha256 of every file in the module glob in both runs.
- The five event sites shown as a diff, with the `GorAVLogSink` call quoted exactly as it appears in your `GorAVCore`, **the declaration line and that file's sha256**, and a statement that no sixth site emits and no `print` was added.
- One line saying what `logSink`'s default is in the session and what happens when a host replaces it, so the next reader knows the channel prints without anyone's help.
- One README line for `CALLER-subtitles`: the row id, the product shas, the run's count, and the gor stdout question answered as "carried to the desk" rather than assumed.

LIGHT: no macOS run. Secret scan per the standing line.

## Why fifty lines, as arithmetic rather than taste

`[gorav]` stdout lands in `gor_direct.log` at the root of the owner's diag bundle, through the `dup2` at `Controller/Session.swift:143-181` plus `build.sh:3248`. That file has a **10 MB cap**, and the collector keeps its head and tail with a `TRUNCATED` note instead of rotating. At the bundle's own rate a ten-minute window already lands at about 10.2 MB, so the file reaches its cap on a normal session.

Two consequences, and the second is new in v4:

- the under-fifty assertion is not a style preference, it is what keeps this module's lines inside a file that may be cut in the middle;
- **the acceptance also requires that the bundle file shows no `TRUNCATED` marker.** A run whose bundle was cut proves the line may exist, not that it survived. If the marker is there, the card is not done, and the report says so instead of quoting a line that may have been in the part that was dropped.

## What the archive search found before this card was cut (rule 24)

`grep -rl 'GorAVLogSink' returns/ | wc -l` -> `45`, five of them the sink file itself. The one that matters is `returns/in2-141/new-files/Sources/GorAVCore/GorAVLogSink.swift`: `public typealias GorAVLogSink = @Sendable (String) -> Void`, and `public let gorAVDefaultLogSink: GorAVLogSink = { line in print(line) }`. The session's `logSink` property follows in2-141's wiring with one deliberate difference: in2-141 defaults it to nil and lets the host set the default sink, and v4 defaults it to the default sink because gor is not a host that sets it. The tests' capturing-closure shape is in2-141's.
