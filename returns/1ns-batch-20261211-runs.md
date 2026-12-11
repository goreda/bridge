# 1ns batch runs, 2026-12-11: 231-240 and 250

**Which gorav main these numbers belong to.** `git ls-remote origin refs/heads/main` on
`goreda/gorav`, run 2026-12-11T04:17:32+03:00, printed
`1351be55f753feff8d48f8e2cdf342325b7bd616`. The cards pin their own base, and every run below
is against that pin, `0c01c0c7` (snapshot `snapshots/main-bytes/gorav-0c01c0c7`), which is eight
commits behind today's main. What changed in the two modules between the pin and 1351be55 is
recorded in the section "Snapshot question" at the end.

Out-of-band runs of the eleven returns mirrored in round 214. No Codemagic minutes.
Linux Swift 6.0.3 (`/home/sandbox/swift-6.0.3`), no macOS step.

Method, the same for every card. The module is built from the pinned snapshot
`snapshots/main-bytes/gorav-0c01c0c7/Sources/<module>/*.swift` with the return's product
file swapped in for the same-named file, then the return's runner is compiled against it
with `-parse-as-library` and run. The base run uses the same runner against the return's
base export placed in the same module. GorAVSubtitles is 17 files; the two GorAVPlaybackCore
cards (239, 240) are built from the product file alone because that module's other 88 files
pull in GorAVCore, GorAVNativeProbeKit and Glibc, and both product files are Foundation-only.
Every base export matched the snapshot bytes exactly where the two can be compared
(`SubtitleAutoLoad.swift` `5a99db1d…`, `EmbeddedVolumeState.swift` `e95c97ab…`).

## Product returns

| Card | Product file (sha256) | Expected | Card run | Base run |
|------|----------------------|----------|----------|----------|
| 1ns-237 | `SubtitleAutoLoad.swift` `02fbb3bd…` | n=10 | **`ALL_CHECKS_PASS n=10`, exit 0** | red, `type 'SubtitleAutoLoad' has no member 'searchDirectories'` (runner :17, :20, :23) |
| 1ns-238 | `SubtitleAutoLoad.swift` `bbad8902…` | n=12 | **`ALL_CHECKS_PASS n=12`, exit 0** | red, `cannot find 'SubtitleAutoLoadMode' in scope` (runner :18, :19, :20) |
| 1ns-239 | `EmbeddedVolumeState.swift` `d01ef715…` | n=9 | **`ALL_CHECKS_PASS n=9`, exit 0** | red, `value of type 'EmbeddedVolumeState' has no member 'muteReading'` (runner :22) |
| 1ns-240 | `AudioTrackPlan.swift` `6f46e18f…` | n=7 | **`ALL_CHECKS_PASS n=7`, exit 0** | red, `type 'AudioTrackPlan' has no member 'current'` (runner :31) |
| 1ns-250 | `SubtitleSidecarPlan.swift` `b5487b9a…` | n=7 | **does not compile** | red, `no member 'selectForSlot'` (runner :25), but meaningless while the card run cannot build |

### 1ns-239 used the fixed copy

The run above used `returns/1ns-239/1ns-239/MUTE-tests-fixed-S8.swift`, the desk-approved
one-line fix (`var s = $0; return s.setMuted(true)`). The lab's own mirrored copy was run
too, against the same module, and it fails to compile exactly where the desk said it would:

```
returns/1ns-239/1ns-239/MUTE-tests.swift:37:38: error: cannot use mutating member on immutable value: '$0' is immutable
```

So the desk's ruling is confirmed by the compiler, and the fixed copy is the one that
produces `n=9`.

### 1ns-250 does not compile, and the card is what asks for the collision

`returns/1ns-250/1ns-250/SubtitleSidecarPlan.swift:82` declares
`public struct SubtitleSidecarSelection`, and the module already carries
`public enum SubtitleSidecarSelection` at `Sources/GorAVSubtitles/SubtitleSidecarSession.swift:7`.
Built into its own module, the file fails before any test runs:

```
SubtitleSidecarPlan.swift:82:15: error: invalid redeclaration of 'SubtitleSidecarSelection'
SubtitleSidecarPlan.swift:139:19: error: 'SubtitleSidecarSelection' is ambiguous for type lookup in this context
```

The name is not the return's invention: `packets/dia-20261211-0230/1ns-250/TASK.md:19` orders
exactly `public struct SubtitleSidecarSelection`. The return followed the card; the card's
name collides with a type the module already has. A re-cut needs a different name in the card,
not a different return.

## Counting re-cuts

| Card | Product file (sha256) | Expected | Card run | Base run |
|------|----------------------|----------|----------|----------|
| 1ns-231 | `SubtitleCue.swift` `493e4434…` | n=36 | **`ALL_CHECKS_PASS n=36`, exit 0** | red, `no member 'timingRefusal'` (runner :119, :121, :122) |
| 1ns-232 | `SubtitleTypography.swift` `7b727015…` | n=4 | **`ALL_CHECKS_PASS n=4`, exit 0** | red, `'SubtitlePositionBounds' has no member 'letterSpacing'` (runner :22-:24) |
| 1ns-233 | `SubtitleTypography.swift` `afe3a604…` | n=8 | **does not compile** | red, `no member 'margins'` (runner :24) |
| 1ns-234 | `SubtitleCue.swift` `3d940038…` | n=7 | **`ALL_CHECKS_PASS n=7`, exit 0** | red, `no member 'readSubPos'` (runner :23) |
| 1ns-235 | `SubtitleCue.swift` `f1d3485d…` | n=6 | **`ALL_CHECKS_PASS n=6`, exit 0** | red, `no member 'readSubScale'`, `cannot find 'SubScale'` (runner :23) |
| 1ns-236 | `SubtitleCue.swift` `20add07a…` | n=5 | **`ALL_CHECKS_PASS n=5`, exit 0** | red, `no member 'readSubStart'`, `cannot find 'CueTimeRead'` (runner :25) |

### 1ns-231: the count is 36, not the card's 37

`packets/dia-20261211-0125/1ns-231/TASK.md` says "37 helper-call sites". The return derives 36
and expects `n=36`; the run prints `n=36`. The card's 37 is the raw `expect(` site count
including the helper definition and the failure-only catch legs, which never execute on a
green run. The run agrees with the return's derivation.

### 1ns-233 does not compile: a missing public init

`returns/1ns-233/ret233/files/SubtitleTypography.swift:148` declares
`public struct SubtitleMargins` with `public let x` and `public let y` and no explicit
initializer, so its memberwise init stays internal. The runner constructs it from outside
the module at `returns/1ns-233/ret233/B05-tests.swift:24` and `:37`:

```
B05-tests.swift:24:118: error: 'SubtitleTypography.SubtitleMargins' initializer is inaccessible due to 'internal' protection level
```

One `public init(x:y:)` closes it. Nothing else in that file fails.

## Tally

Nine of eleven return a counted green with the expected number (237, 238, 239, 240, 231, 232,
234, 235, 236). Two do not compile: 233 for a missing public initializer, 250 because the card
names a type the module already has. Every base run that could build went red naming the absent
symbol the return predicted, so the reds are the expected reds and not module noise.

## Snapshot question: the pin is 0c01c0c7, main is 1351be55

`git diff --name-status 0c01c0c7 1351be55 -- Sources/GorAVSubtitles Sources/GorAVPlaybackCore`
names three files, and every one of the three changes is a pure addition (118 insertions, 0
deletions):

- `Sources/GorAVPlaybackCore/AudioTrackPlan.swift` (+32): the CONF-global-slang
  `preferences(configured:)` and `LanguagePreferenceRefusal`. **This is 240's own product file.**
- `Sources/GorAVSubtitles/SubtitleController.swift` (+41): a sibling of the seven GorAVSubtitles
  cards.
- `Sources/GorAVPlaybackCore/ChromeStateModel.swift` (+45): a sibling, irrelevant to 239 and 240
  because both are built from their product file alone.

So exactly one of the nine counted greens touches a file that changed: 240. Re-run results:

| Card | Against the 1351be55 module tree | Note |
|------|----------------------------------|------|
| 1ns-237 | `n=10`, exit 0 | unchanged |
| 1ns-238 | `n=12`, exit 0 | unchanged |
| 1ns-231 | `n=36`, exit 0 | unchanged |
| 1ns-232 | `n=4`, exit 0 | unchanged |
| 1ns-234 | `n=7`, exit 0 | unchanged |
| 1ns-235 | `n=6`, exit 0 | unchanged |
| 1ns-236 | `n=5`, exit 0 | unchanged |
| 1ns-239 | not re-run | built from its product file alone; no module sibling in play |
| 1ns-240 | `n=7`, exit 0, standalone | see below |

240 needs care on landing, not on running. Its returned `AudioTrackPlan.swift` is the pinned
base plus `AudioTrackSelection` and `current(from:selected:)`; it carries no `preferences(configured:)`,
because that function did not exist at the pin and main added it afterwards. Compiled on its own
it still prints `n=7` and exits 0, and the runner against today's main file fails to build because
`current` is not there yet. But replacing the file on today's main would delete the 11 lines of
CONF-global-slang work that now live in it, so the card needs a re-cut on 1351be55 rather than a
straight file swap.

## Round 215 corrections, compiled

- **1ns-233, corrected:** the packet's product file now declares `public init(x: Double, y: Double)`
  on `SubtitleMargins` (`packets/dia-20261211-0125/1ns-233/files/SubtitleTypography.swift`, sha256
  `55269280a882d58f83080640c56c7cd958042c567c77898f2a055c7c85bdeb4a`). Card run:
  **`ALL_CHECKS_PASS n=8`, exit 0.** Base run: red, `type 'SubtitleTypography' has no member
  'margins'` at runner :24, the predicted red.
- **1ns-250, corrected card, no corrected product file:** round 215 fixes the card text
  (`SubtitleSidecarSlotSelection`, `packets/dia-20261211-0230/1ns-250/TASK.md:19`) but ships no
  new `SubtitleSidecarPlan.swift`; `returns/1ns-250/1ns-250/SubtitleSidecarPlan.swift` is still
  `b5487b9a…` and still declares the colliding name at line 82. There is nothing to compile for
  250 until the return is re-cut, and renaming it here would be patching the return, which is the
  desk's job and not mine.

## Round 216 runs: 250 v2, 251, 253 v4

Run against the captured 1351be55 module tree (`snapshots/main-bytes/gorav-1351be55-modules/`),
same method as the batch.

| Card | Product file (sha256) | Expected | Card run | Base run |
|------|----------------------|----------|----------|----------|
| 1ns-250 v2 | `packets/dia-20261211-0230/1ns-250/files/SubtitleSidecarPlan.swift` | n=7 | **`ALL_CHECKS_PASS n=7`, exit 0** | red, `no member 'selectForSlot'` |
| 1ns-251 | `EmbeddedVolumeState.swift` `63f91fb0…` | n=7 | **`ALL_CHECKS_PASS n=7`, exit 0** | red, `type 'EmbeddedVolumeState' has no member 'launchReading'` (runner :14) |
| 1ns-253 v4 | `MetalPresenterTelemetry.swift` `d38a879f…` | n=15 | **does not compile** | base module builds; runner red at `PRESENTLOG-tests.swift:53`, `cannot find 'MetalPresenterLogLine' in scope`, which is the predicted red |

250 v2 is the corrected card with its product file finally in the packet: the struct is
`SubtitleSidecarSlotSelection` and the module's existing enum is untouched, so it compiles and
counts n=7.

251's module glob matches its README (`EmbeddedVolumeState.swift` `63f91fb0…`), and its base run
names the absent `launchReading`.

### 1ns-253 v4 does not compile, and the fault is inside its own telemetry file

The three-module shape from the return's README builds GorAVCore (2 files, `02b300ed…` and
`9189f43f…`) and GorAVPlaybackCore (`CaptureStats.swift`, `5c313798…`) cleanly. The presenter
module then stops:

```
MetalPresenterTelemetry.swift:169:16: error: ambiguous use of 'line(for:)'
    |                `- error: ambiguous use of 'line(for:)'
```

Line 167 declares `public static func line(for event: MetalPresenterLogEvent?) -> String?` and
its body, after `guard let event`, calls `line(for: event)`. Two overloads are in scope there:
the non-optional one at `:152` and the optional one that contains the call, so the compiler
cannot pick. A cast at the call site (`line(for: event as MetalPresenterLogEvent)`) or a
different name for the optional wrapper closes it. Nothing else in the return fails, and the
base run shows the runner's red on the absent `MetalPresenterLogLine`, so the module and the
test fragment are otherwise sound.

## Round 217 runs: 240 v2, 253 v5

| Card | Product file (sha256) | Expected | Card run | Base run |
|------|----------------------|----------|----------|----------|
| 1ns-240 v2 | `packets/dia-20261211-0150/1ns-240/files/AudioTrackPlan.swift` `59a3f0a9…` | n=7 | **`ALL_CHECKS_PASS n=7`, exit 0** | red, `type 'AudioTrackPlan' has no member 'current'` (runner :31) |
| 1ns-253 v5 | `packets/dia-20261211-0435/1ns-253/files/MetalPresenterTelemetry.swift` `2f375220…` | n=15 | **`ALL_CHECKS_PASS n=15`, exit 0** | red, `cannot find 'MetalPresenterLogLine' in scope` (runner :53) |

Neither count moved, which is what the cards promised.

**Which shell produced these two counts.** Both packets ship their test file as a fragment with no
`@main`, so each run used the return's own runnable counting harness: `returns/1ns-240/ret240/AUDIO-tests.swift`
for 240 v2 and `returns/1ns-253/ret253v4/PRESENTLOG-tests.swift` for 253 v5. The product file and the
base export are the packet's own. The assertion counts are the cards' own, 7 and 15. That is a
different claim from "the card's runner", and a reader comparing a card's expected count against this
log needs the distinction: the number is the card's, the shell around it is the return's.

240 v2 is cut against the 1351be55 bytes the desk took from
`snapshots/main-bytes/gorav-1351be55-modules/Sources/GorAVPlaybackCore/AudioTrackPlan.swift`
(`e4ceeb19…`), so this run is on current bytes rather than on the 0c01c0c7 export. Its packet
ships the assertions as a fragment, so the run used the runnable counting runner from
`returns/1ns-240/ret240/AUDIO-tests.swift`, which carries the same 7 assertions; the product
file and the base export are the packet's own.

253 v5 closes the ambiguity: the presenter module now builds (it did not in v4), and the call at
`MetalPresenterTelemetry.swift:169` binds to a String first rather than an overload being added.
The packet's `PRESENTLOG-tests.swift` is a fragment, so the run used the runnable runner from
`returns/1ns-253/ret253v4/PRESENTLOG-tests.swift` with the v5 telemetry, the v4 GorAVCore pair
(`02b300ed…`, `9189f43f…`) and `CaptureStats.swift` (`5c313798…`).

## Round 218 cards: 254, 255, 256, 257, base runs only

These four packets carry a card, a base export and a test fragment, and no product file: they are
assignments, not returns. So there is no card run to make, and what can be checked now is the base
line each card predicts.

| Card | Module built from | Base run |
|------|-------------------|----------|
| 1ns-254 rotate | `files/base-HostTransform.swift` (`7d9e3f3f…`), builds clean | red, `cannot find 'frameRotation'`, `'FrameRotation'`, `'VideoRotationRefusal'`, `'RotatedExtent'` |
| 1ns-255 par | same base file, builds clean | red, `cannot find 'pixelAspect'`, `'PixelAspect'`, `'PixelAspectRefusal'` |
| 1ns-256 avsync | `files/base-PlaybackCore.swift` (`bf5e709b…`) | see below |
| 1ns-257 audio-params | none: the card's file is new at this ref | red, `cannot find 'AudioOutputParams'`, `'AudioParamsRefusal'`, `'audioOutputParams'` |

### 256 and 257 cannot get a module-faithful base run on this box

Superseded by "The PlaybackCore closure closes, and the two cards can have a real base run" at the
end of this file: the module does close off macOS, with four modules and 146 files, and the two
cards' base runs are real. The text below is kept as it was written, because the belief and its
correction are both part of the record.

`base-PlaybackCore.swift` is `Sources/GorAVPlaybackCore/PlaybackCore.swift` at 1351be55 byte for
byte. Built alone it stops at `no such module 'GorAVCore'`; with GorAVCore's log files it stops at
`SourceFrame` and `SourceSession`, which are in GorAVCore, and then at `AtomicU64`, which is
`SPSC.swift` in the same module, and then at `TimingLedger`, which pulls `AudioStopOutcome`, and so
on. GorAVCore itself does build in full on this box once the C module GorAVCAtomics is compiled
(22 files, clean), but the PlaybackCore side does not close: of the 99 captured files, the 9 that
import GorAVNativeProbeKit cannot build at all here, and the remaining 90 still need `FrameUniforms`,
which is not in the capture.

What is established without that build: every symbol the two cards add is absent from the module as
captured. `AVSyncReading`, `AVSyncRefusal` and `avSyncReading` appear in 0 of the 116 captured files;
`AudioOutputParams`, `AudioParamsRefusal`, `AudioChannelLayout` and `audioOutputParams` likewise in 0.
And each fragment's compile stops naming exactly those symbols. That is the card's claim, measured;
what is missing is a module build to make the red a compile of the module rather than a compile
against a partial one.

Consequence for the desk: the two PlaybackCore cards' base-run instruction assumes a module build
the file set does not support on Linux. Now that the whole module is captured, the desk can name a
glob that actually closes, or accept the symbol-absence evidence above.

### Which directory holds HostTransform.swift at 1351be55

Both, with identical bytes: `snapshots/main-bytes/gorav-1351be55/Sources/GorAVPlaybackCore/HostTransform.swift`
and `snapshots/main-bytes/gorav-1351be55-modules/Sources/GorAVPlaybackCore/HostTransform.swift` are
both `7d9e3f3f355689d6f1e558f1a14c5d096c931ba02ca3d5dbfa712f19bddd2d49`. The first is the six-file
AspectFit seam capture and the second is the module capture. So the two video cards name a directory
that does hold the file at the right bytes; it is just not the directory that holds the module.

## The PlaybackCore closure closes, and the two cards can have a real base run

Round 219 was cut on the premise that the PlaybackCore module does not close off macOS. That premise
was true of the capture I held at the time and false of the module. The closure walk from
`Sources/GorAVPlaybackCore` at 1351be55 ends at four modules, and all four build on Linux:

| Module | Files | Build |
|--------|-------|-------|
| GorAVCAtomics (C) | 3 | `clang -c -fPIC` + `ar rcs libGorAVCAtomics.a`, clean |
| GorAVCore | 22 | clean |
| GorAVNativeProbeKit | 5 | clean |
| GorAVPlaybackCore | 99 | clean, links in 22 s |

Nothing in the closure needs Metal, AppKit or a Darwin-only import. The earlier stop was a capture
that held one file of the module, not a platform wall, and `FrameUniforms` turned out to live in
`Sources/GorAVPlaybackCore/RenderGraph.swift`, inside the module itself.

With the closure built, the two base runs are real. Each fragment compiled with `import GorAVPlaybackCore`
and a counting `check`, against the module as it stands at 1351be55:

- **1ns-256:** red, and the only undefined names are `AVSyncReading` and `avSyncReading`, exactly the
  card's predicted red.
- **1ns-257:** red, and the only undefined names are `AudioOutputParams` and `audioOutputParams`.

So 256 and 257 can keep their receipt clause. A return that compiles and counts `n=7` against this
module is a card run like any other, and the symbol-absence file is a pre-cut check rather than a
substitute for the run.

Capture: `snapshots/main-bytes/gorav-1351be55-modules/`, 146 files (the closure plus the 17
GorAVSubtitles files), 146 of 146 verified against their blobs, tar 1,536,000 bytes, sha256
`eb8da765262d0e15ff4c1faa986b906f330431e1079bfa20ef2fde310519ca90`, commit `d99339ca`.

## Round 221 runs: the first two returns, both green on the current module

Round 221 landed the first returns of the batch: `returns/1ns-233-v2` and `returns/1ns-250-v2-runner`.
Both were run here, not inherited. Module GorAVSubtitles built from
`snapshots/main-bytes/gorav-1351be55-modules/Sources/GorAVSubtitles` (17 files), Linux Swift 6.0.3,
runner compiled `-parse-as-library` against the built module. That is the module at today's gorav main,
not the 0c01c0c7 pin the earlier inherited runs used.

Product checks before either run, all by `sha256sum` and `cmp` on the files themselves:

| Check | Value | Result |
|---|---|---|
| 233 v2 product vs packet `packets/dia-20261211-0125/1ns-233/files/SubtitleTypography.swift` | `55269280a882d58f83080640c56c7cd958042c567c77898f2a055c7c85bdeb4a` | identical, `cmp` clean |
| 233 v2 runner `B05-tests.swift` | `40e9c2687164db97a1d8d5de8f006feaa5ff88a08f754e3e959b78e1065ab018` | matches its README and the v1 runner |
| 233 v2 base export | `7b727015fca1f0fe0b807f2cf99d8f9cca8eba968ebf4e4edfe6bdad3a149d94` | unchanged from v1 |
| 250 packet product `packets/dia-20261211-0230/1ns-250/files/SubtitleSidecarPlan.swift` | `2f0d38e9c78874ca83ebefc4812bf0029deb54de61b4d2a0bce46d3fa14c1f5c` | the product the runner-only return counts against |
| full v2 product `returns/1ns-250-v2/SubtitleSidecarPlan.swift` vs that packet file | `2f0d38e9…` | identical, `cmp` clean |
| 250 v2 runner `SECONDARY-tests.swift` | `25653486b78f843e954c46fa3ab45f2ba18fa73c030ab88d6ec62949bb72952e` | matches its README and the v1 runner |

The desk's two claims both hold: 233 v2's product is the packet file byte for byte, so the return
confirms the packet rather than correcting it, and 250's runner counts the same product the packet
carries, with the full v2 product identical to it.

### The collision is gone, not merely absent from the fragment

`public enum SubtitleSidecarSelection` is still at
`snapshots/main-bytes/gorav-1351be55-modules/Sources/GorAVSubtitles/SubtitleSidecarSession.swift:7`,
with its two call sites at `:67` and `:76` unchanged. The packet product renames the new type to
`SubtitleSidecarSlotSelection` (`:82`, `:139`, `:141`) and contains no bare `SubtitleSidecarSelection`
anywhere, so nothing redefines the module's enum. The v1 failure was a name collision; the v2 product
does not touch that name.

### Runs

| Card | Run | Module build | Runner build | Exit | Count | Result |
|---|---|---|---|---|---|---|
| 1ns-233 v2 | card, product `55269280` swapped in | ok | ok | 0 | `ALL_CHECKS_PASS n=8` | green, matches the card's settled 8 |
| 1ns-233 v2 | base, export `7b727015` swapped in | ok | fails | n/a | n/a | red: `type 'SubtitleTypography' has no member 'margins'` at runner `:24` and `:27`, and `no member 'SubtitleMargins'` at `:24`, the predicted red |
| 1ns-250 v2 runner-only | card, packet product `2f0d38e9` swapped in | ok | ok | 0 | `ALL_CHECKS_PASS n=7` | green, matches the card's settled 7 |
| 1ns-250 v2 runner-only | base, the module's own `SubtitleSidecarPlan.swift` | ok | fails | n/a | n/a | red: `type 'SubtitleSidecarPlan' has no member 'selectForSlot'` at runner `:25`, the predicted red |

One note on the 250 base red so a later reader does not mistake its cause: the compiler prints two
`unable to type-check this expression in reasonable time` errors at runner `:19` and `:22` before the
`selectForSlot` error at `:25`. Those two are the type checker giving up on the same expressions that
call the absent member, not a separate defect; the named absence is the red.

The 233 v2 green was already reported from a 0c01c0c7 module in round 215 and is now reproduced on the
1351be55 module. The two trees differ in exactly one file of the module,
`SubtitleController.swift`, which gained the `LaunchVisibility` / `LaunchVisibilityRefusal` seam and
`launchVisibility(configured:)` at 1351be55; `SubtitleTypography.swift`, the runner and the base export
are the same in both. So the count is 8 on both trees, which is a stronger statement than the inherited
line alone.

## in2 has not acknowledged the phase-2 brief; that is unacknowledged, not unanswered

The phase-2 brief was committed at 2026-12-11 03:22:27 +03 (`review/PHASE-2.md`, bridge main
`61ee754`), and the inbox lines naming it were written at 03:35. Since then:

- **1ns** has returned cards: `G1255` (1ns-233 v2, 04:24) and `G1257` (1ns-250 v2 runner-only, 04:27),
  both landed in round 221. Neither mentions the brief, so a return is not an acknowledgment either.
- **in2** has nothing newer than `H-0978` at 00:27, and the newest in2 return mirrored in this tree is
  `returns/in2-184`, which is `H-0978`. No in2 entry postdates the brief, and none of the 632 entries
  the desk read mentions PHASE-2 or SYSTEM DESIGN.

The distinction matters and is the reason for this section: a brief that has not been read and a brief
that has been read and declined are different facts, and only the second is about the lab. What the
record can state is that in2 has posted nothing since 00:27, so there is no evidence it read the brief
and no evidence it declined it. Whether in2 has opened the file is not observable from here at all.

## Round 223: the three runner-only returns carry the pairs that were run

G1258, G1259 and G1260 arrived as runner-only mirrors. Each one was compared by `sha256sum` against the
files in the run directories that produced the counts in this record, and against the packet it names,
so the mirrors are not taken on trust:

| Return | Runner | Same bytes as the run here | Product | Same bytes as the packet |
|---|---|---|---|---|
| 1ns-233 v2 runner (G1258) | `B05-tests.swift` `40e9c268…` | yes, `/tmp/runs/1ns-233v2/runner.swift` | `SubtitleTypography.swift` `55269280…` | yes, packet `dia-20261211-0125` |
| 1ns-253 v5 runner (G1259) | `PRESENTLOG-tests.swift` `f58aabc5…` | yes, `/tmp/runs/253v5-card/runner.swift` | `MetalPresenterTelemetry.swift` `2f375220…` and `MetalPresenter.swift` `071135d1…` | yes, packet `dia-20261211-0435` |
| 1ns-240 v2 runner (G1260) | `AUDIO-tests.swift` `32cd4cf7…` | yes, `/tmp/runs/1ns-240v2/runner.swift` | `AudioTrackPlan.swift` `59a3f0a9…`, base `f8b7d8d1…` | yes, packet `dia-20261211-0150` |

The runners in these returns are the counting re-cuts, not the packet's own test files: the packet
carries `f8cab8aa…` for 233 and `3dffc3bd…` for 253 and `8d504657…` for 240, while the counted runs were
made with `40e9c268…`, `f58aabc5…` and `32cd4cf7…`. That is the counting-runner rule working as written,
and it is the reason a reader who diffs the return's runner against the packet will see a difference
that is not a defect.

One label corrected at the desk, not here: G1259 came in marked unrun, while this record has carried
253 v5 at exit 0 `ALL_CHECKS_PASS n=15` since `c4d0e7a5`, with the base red at runner `:53` on the
missing `MetalPresenterLogLine`. The card is closed on a count that already existed; nothing was
re-opened and no returned README was edited.

## Round 224: the desk's two refusals check out against the closure

Round 224 refused two backlog rows as cards because main already implements them. Both references were
read in the 1351be55 closure before accepting the refusal:

- CONF-global-slang: `AudioTrackPlan.preferences(configured:)` at
  `snapshots/main-bytes/gorav-1351be55-modules/Sources/GorAVPlaybackCore/AudioTrackPlan.swift:101`, and
  `LanguagePreferenceRefusal` at `:134` of the same file. Present, at the lines named.
- LAUNCH-sub-visibility: `LaunchVisibilityRefusal` at `SubtitleController.swift:78`,
  `LaunchVisibility` at `:83` and `applyLaunchVisibility` at `:112`. Present, at the lines named.

The three uncut rows are the ones whose types are not in the capture: AspectFit, RendererTargetSize and
MetalRenderer live in GorAVMetalPresenter, and the only occurrences of those names anywhere in the
146-file closure are doc comments in PlaybackCore and Core pointing at that file, not the types
themselves. `FrameUniformABI.swift` is in the capture and was read: no property seam. So the refusal
rests on the rule that no card is cut against a file nobody has read, and it holds.

## Six gate rows closed by portable runs against the 146-file closure

The gorav architect's source rows have harnesses in the tree, and seven gate rows close on runs rather
than on a Mac build. Every target file was blob-checked against the closure at `d99339ca` before the run,
and every harness came from gorav at the same ref:

| Row | Harness | Target (blob) | Exit | Printed count |
|---|---|---|---|---|
| CONF-global-sub-font-size | `Sources/subtitle-tests/SubtitleControllerTests.swift` | `SubtitleTypography.swift` `d078258d` | 0 | `ALL_CHECKS_PASS n=37`, with F224-1 to F224-8 all PASS |
| LAUNCH-sub-visibility | same file | `SubtitleController.swift` `4f1f0166`, `launchVisibility` :97 and `applyLaunchVisibility` :112 | 0 | the same `n=37`, with LV1 to LV7 all PASS |
| CONF-global-slang | `Sources/audio-delay-tests/main.swift` | `AudioTrackPlan.swift` `82c0b51c`, `preferences(configured:)` :101, `LanguagePreferenceRefusal` :134 | 0 | `audio-delay-tests: 38 PASS, 0 FAIL`, S1 to S7 among the 38 |
| LAUNCH-pause | `Sources/chrome-state-tests/main.swift` | `ChromeStateModel.swift` `4eebca8b`, `launchPause` | 0 | `FINAL pass=23 fail=0 (vectors 9, compared steps 200)`, all five launch-pause blocks passed |
| CONF-global-sub-color and CONF-global-sub-border-color | `Sources/subtitle-tests/ASSTests.swift` | `ASSParser.swift` `4f50699b` | 0 | `ALL_CHECKS_PASS n=49`; both row ids name this one run |

Counts are what the harness printed, not what was predicted. Two of them differ from the static counts in
the brief and both differences are mechanical, not failures:

- The subtitle controller harness has 37 checks in one executable, so `n=37` is the whole file. F224 is 8
  of those and LV is 7, each counted from the printed `PASS` lines.
- `ASSTests.swift` has 62 `expect(` occurrences: 1 is the helper's own definition, 3 sit inside the
  `expectThrows` helper on its failure paths, and 58 are in `main()`. Nine of those 58 are
  `guard ... else { expect(false, ...) }` failure branches that a passing guard never reaches, so the
  run executed 49 and printed `n=49`. The static 62 is not an executed count.

### What the run needed beyond the closure, stated plainly

`GorAVSubtitles` builds from the closure's 17 files against `GorAVCore` and needs nothing else (16 of the
17 import Foundation and nothing more). The two PlaybackCore harnesses are the exception:

- Compiling anything against the closure's `GorAVPlaybackCore.swiftmodule` requires the `GorAVCAtomics`
  module map, which is in the closure but was not in the built module directory; it was compiled from
  `Sources/GorAVCAtomics` (`gorav_atomics.c` plus its module map) with clang.
- `audio-delay-tests/main.swift` imports `GorAVAudioClockSwift` for `AudioPacingPolicy`, and that module
  is not in the 146-file closure at all. It was built from `Sources/GorAVAudioClockSwift` at the same ref,
  together with its C module `GorAVAudioClock` (`gorav_audio_clock.c`).

So the harness code and the target files are the closure's bytes, but two modules those harnesses link
against come from elsewhere in gorav at the same ref. The rows are not closed on a read and not closed on
a partial build; they are closed on real compiles and runs, with that scope named here rather than left
to be discovered. The `GorAVSubtitles` rows (font-size, visibility, colour, border colour) need nothing
outside the closure.

Build directory: `/tmp/runs/gates/build`, modules `GorAVCore`, `GorAVNativeProbeKit`, `GorAVPlaybackCore`,
`GorAVSubtitles`, `GorAVAudioClockSwift`, plus the C modules `GorAVCAtomics` and `GorAVAudioClock`. Linux
Swift 6.0.3.

## A release that changes the prefix but not the token is invisible to release-watch

middots release `20261211-capture-chip-r1` moves the served prefix from `20261210-mailing-middots-r1`
to `20261211-capture-chip-r1` and keeps the module token `v=20261210-mailing-middots-r1` everywhere: 42
references inside `app.js` in both prefixes, same value. `release-watch.js` compares the token on its own
module URL (`:10`) with the token it reads off the served `index.html` (`:31`) and reloads only when they
differ (`:33`). It never compares the path. So a tab still running the previous release computes
`live === OWN` and does not reload, and the release reaches only tabs somebody reloads by hand.

It is not a cache risk: the path change already gives every module a distinct URL, so nothing stale can
be served and no two module instances share a URL. The cost is one delayed self-reload on an open tab.

The reason this needs writing down is the gate, not the token. `build-pages` checks that the token is
coherent across the module graph (658 references, 244 files, 3 trees) and coherence is agreement among
the references, not agreement with the served release, so a token that is stale but internally
consistent passes it silently. The lane adds a failure, not a warning, for a new prefix directory in the
tree without a changed token.

## A release manifest covers the prefix and says nothing about the rest of the tree

middots `20261211-capture-chip-r1` was described as a one-clamp release because the diff between the
20261210 and 20261211 prefixes is two files. That is a true statement about the release and not about the
served tree. Measured against the tree at the release tip:

- 529 paths change between the live commit and the tip, +128,040/-6. 261 are the new prefix, which the
  manifest covers (261 entries, `c3940e5a…`, and `build-release.mjs` verifies exactly those bytes and
  hashes before copying the prefix). 261 are the `dist/` mirror of the same prefix. 7 sit outside both:
  `index.html`, `dist/index.html`, the root `admin-transcribe-surface.js`, `build-release.mjs`,
  `docs/capture-chip-and-mailing-2026-12-11.md`, `test/capture-chip-viewport-browser.mjs` and the
  manifest itself.
- At the tip 21,332 tracked files are outside the prefix, so a manifest is not a coverage claim about the
  tree and never was. The defect is in the describing, not in the manifest: any claim about what a deploy
  changes has to be measured against the served tree.
- Only one changed file outside the manifest decides what the page loads, and it is the entry pin
  (`index.html` and its `dist/` twin, byte-identical to each other).
- Two copies of the same file now differ by one line. The root `admin-transcribe-surface.js` goes
  43,696 B `4b2e4523…` to 45,310 B `1c789ed6…`; the prefix copy is 45,019 B `b067f161…`. Both took the
  same clamp (+1,614 B each), and the 6-line difference is the `silent_audio` line that the release
  deliberately excludes, present in the root copy and absent from the prefix copy. The page loads the
  prefix copy, which is the one the chip test ran on; whether the root copy is reachable at a URL the app
  requests is a question for the served output, not for this tree.

## What the middots deploy actually serves, measured on the live host

Before the deploy, read from the served bytes at 2026-12-11 05:20 rather than from the repo:

- `middots.com` and `www.middots.com` both serve `/admin-transcribe-surface.js` as 43,696 B, sha256
  `4b2e4523…`, which is the root file's bytes and not the committed `dist/` copy (`17817c86…`).
- The entry pin today is `/20261210-mailing-middots-r1/app.js?v=20261210-mailing-middots-r1`.
- `dist/index.html`, `test/check-gate.mjs`, `build-pages.sh` and `MERGE-NOTES.md` all return 404 on the
  live host, although all four exist in the repo.

So the published artefact is a build produced at deploy time from the root through the allowlist, and the
committed `dist/` is not what a visitor gets: a committed dist that disagrees with the root is cosmetic,
and any future claim about live bytes has to come from the served host.

That makes the served change of release `343aa53d` three things, not one: the new prefix at 261 files,
the `/index.html` entry pin, and `/admin-transcribe-surface.js` at the root path moving
43,696 B `4b2e4523…` to 45,310 B `1c789ed6…`. The root move is the same clamp the prefix got (+1,614 B);
the `silent_audio` line is already live at the root path from an earlier deploy and stays there, which is
why the root diff is 26 clamp lines and nothing else. The page never requests that root path (the prefix
`app.js` imports `transcribe-mount.js` relatively and that imports the surface relatively), but the
published `/capture-harness` page does load it, so the root file is live and does change.

Post-deploy read, on both hosts: the entry pin names `20261211-capture-chip-r1`; `/admin-transcribe-surface.js`
is 45,310 B `1c789ed6…` with the `silent_audio` branch still present; and the diff against the baseline
saved from this read is 26 clamp lines and nothing else.

## Toolchain, and the gate's two readings (2026-12-11)

**The Linux toolchain is a download, not a missing capability.** Swift 6.0.3 for ubuntu22.04 comes
from swift.org (`swift-6.0.3-RELEASE-ubuntu22.04.tar.gz`, 784,207,421 B) and unpacks to
`/tmp/swift-6.0.3-RELEASE-ubuntu22.04`, where `swiftc --version` answers `Swift version 6.0.3
(swift-6.0.3-RELEASE)`. A host reset wipes `/tmp`, so any card that needs `swiftc` carries that
784 MB download in its critical path and should say so instead of claiming no toolchain exists.

**1ns-259, measured on that toolchain:** module build rc 0, runner build rc 0, card run printed
exactly one line `ALL_CHECKS_PASS n=10`, exit 0; base run over the 17-file closure without the
product does not compile, rc 1, 25 errors, first at `SUBSCALE-tests.swift:14:15`
`cannot find 'launchSubScale' in scope`.

**The delivery gate's ceiling is two readings, and the host decides which one you get:**

| host | steps | ok | FAIL | NOT_RUN | verdict |
|------|-------|----|------|---------|---------|
| no compiler on PATH | 14 | 6 | 0 | 8 | INCOMPLETE, exit 2 |
| Swift 6.0.3 on PATH | 14 | 13 | 0 | 1 | INCOMPLETE, exit 2 |

Each step now declares the host it needs (`None`, `swiftc`, macOS frameworks) and the requirement
decides the verdict before the step runs: requirement absent is NOT_RUN with the requirement named,
requirement present is the step's own exit. So a missing host cannot turn into a red tree and a
real failure cannot hide behind NOT_RUN. The one NOT_RUN on a compiler host is `camera_effects`
(macOS frameworks: `AVCaptureReactionType`, `CFTimeInterval`); with that step declared, nothing else
is left, so a Linux run with a compiler reports 13 ok and INCOMPLETE. The FAIL that stood here was
`signal_test`'s tail asserting a pp-split census pin that no longer matched the tree; it is refreshed
on `lane/gor/gate-231` (`627a683c`) with its derivation recorded in the manifest's `pin_note`: the
rebuild against this tree is `e9fd1ba7…`, the old `5a1cb26b…` was written at `a2cd4836`
(2026-12-10 19:15), and substituting exactly one line back reproduces it - `ece604bd` added
`MainThreadDiag.count("wake.vr")` inside the VR180Controller section at `ThreeD/VR.swift:568`, which
is the whole delta. Every part is traced to served bytes. Still stale and untouched:
`CONTROLLER_PINS['InputController.swift']`, which stopped matching the served Controller/Input.swift
section after `93814cfd` and `07e9b495`.

**Where the correction's numbers live.** Round 236 said AppKit and Metal are why the eight native
steps stay NOT_RUN; round 237 replaced that sentence, and the measurement behind it is here: three
of the eight were blocked by exactly the missing compiler and pass on Linux once it exists, four
were failing on their own snippets and are repaired on `lane/gor/gate-231` (`74c6725e`), and one
(`camera_effects`) is the only genuine framework gap.

**Cost, measured rather than asserted:** one gate run is 39 s with a compiler present. The dominant
step is `architecture_run` at 13.8 s, then `signal_test` 7.0 s, `subtitle_face_watchdog` 4.8 s,
`vision_worker` 4.5 s; the other ten are under 3 s each. The gate's own drill runs the full gate
once per case and defaults to five cases, so it now takes about 4.5 minutes; one case measured 54 s.
That is the price of running every step instead of stopping at the first failure.
