# 1ns batch runs, 2026-12-11: 231-240 and 250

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
