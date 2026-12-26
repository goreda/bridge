# in2-205 - OBS-F09: the decoder-level drop count is an honest absence with its reason

Block dia-20261212-1110. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `7e9446b5` (shipped main).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 12 of `BACKLOG-IN2TINCT.md`'s 15:33 refill. Measured at the base:

- `Sources/GorAVPlaybackCore/PlaybackCore.swift`, **91,489 B, 1,690 lines**, git blob sha1 `[product blob]`, content sha256 `e96d93b8...` (measured at `7e9446b5`)
- `PumpStats` **`:722-733`** carries `shown`/`dropped`/`waits` **`:723`**, `fencedShows` **`:725`**, `outOfOrderDrops` **`:732`**, `nonFiniteDrops` **`:733`**
- grep across the whole export: **no** `decoderDrop`, **no** `dropCount` - the product has no decoder-level drop counter at this pin

**Consumer, and what a user sees wrong:** the stats surface answers "how many frames did the decoder drop". There is no such number, and the two nearest counters are not it: an out-of-order or non-finite drop is a pump-side rejection of a frame that *arrived*, not a frame the decoder failed to produce. The failure this card prevents is a **zero** - a report that answers the decoder question with `0`, or with `outOfOrderDrops` standing in, reads as "the decoder dropped nothing", which nobody measured. The viewer sees a clean-playback claim in the stats while frames are missing.

## The rule this card pins

**A named absence, not a zero, and not a neighbour.** The answer for the decoder scope is `.absent(.notCarried)` and can never be counters; the answer for the pump scope is the four counters it was given, even when all four are zero. A zero therefore only ever means a pump counter that was really zero, and the absence's own description names `dropped`, `outOfOrderDrops` and `nonFiniteDrops` as pump-side counters, not decoder drops. The four pump fields keep `PumpStats`' own names, so a report reads straight back against the runtime.

`PlaybackCore.swift` is carried as the reference and is **not edited**.

## The copy this card carries, and where it diverges

The first version of this card carried the anchor file as a `5d90e4a7` snapshot (78,668 B, 1,413 lines, blob `dd7ae6d5`), which is **not** the shipped file: at shipped main `7e9446b5` the same file is 91,489 B / 1,690 lines. The two diverge at **line 489**, where shipped inserts the `TYPED READINGS OF THE PUMP'S OWN FACTS` block (1ns-273 eof-reached, 1ns-272 pause, 1ns-274 pace anchor) - 278 lines that push `PumpStats` from `:489` to `:722`. The copy carried below is now the shipped file itself, so the anchors above and the copy agree.

A reader who finds an old snapshot in a packet is not looking at a stale card: the card was cut against an export that was 94 commits behind, and the copy has since been replaced with the shipped bytes.

## Anchor expiry - these numbers are a snapshot, not a constant

The anchors above are true **as of `7e9446b5`**. They move when the file moves, and it is already queued to move: the `warnings-zero` lane carries `PlaybackCore.swift` at blob `[product blob]` (content sha256 `8d6836e7...`, 100,532 B, 1,847 lines).

**An anchor moves by the hunk it sits above, not by the file's growth.** The file grows 157 lines, but only from the first changed hunk onward, and that hunk is `:466`. So when `warnings-zero` lands: `PumpStats :722` becomes **`:810`** (+88), while `PushOutcome :1573` becomes **`:1730`** (+157). Measured on the lane, not derived:

| anchor | `7e9446b5` | `warnings-zero` | shift |
| --- | --- | --- | --- |
| `PumpEndReason` | 221 | 221 | +0 |
| `EndOfStreamFacts` | 510 | 598 | +88 |
| `PauseFacts` | 600 | 688 | +88 |
| `PaceAnchor` | 666 | 754 | +88 |
| `PumpStats` | 722 | 810 | +88 |
| `PushOutcome` | 1573 | 1730 | +157 |

A first version of this section said `:879`, which applied the file's 157-line growth to an anchor sitting above most of it. That number was wrong and is withdrawn here rather than left in a landed card. **On a tree that has landed `warnings-zero`, re-read the anchors; do not add a constant.**

The same rule applies to every file that lane touches: a card whose anchor sits **below** that file's first changed line moves, and one above it does not. The earliest first-changed lines are the dangerous ones - `PacketFeedMachine :14`, `Package.swift :28`, `LeaseTable :33`, `SeekComposition :70` - because almost every anchor in those files sits below them.

Hash labels matter here and were the source of a false alarm in this round: `f257ee4d` is a **git blob sha1** and `e96d93b8` is a **content sha256** for the same 91,489 bytes. A hash written without its kind can look like a contradiction when it is the same file.

## Required surface

New file `Sources/GorAVPlaybackCore/DecoderDropCount.swift`:

1. `public enum DropCountScope: String, Equatable, Sendable, CaseIterable` with `decoder` and `pump`.
2. `public enum PumpDropField: String, Equatable, Sendable, CaseIterable` with `dropped`, `outOfOrderDrops`, `nonFiniteDrops`, `fencedShows`.
3. `public enum DecoderDropCountAbsence: Error, Equatable, Sendable, CustomStringConvertible` with exactly one case `.notCarried`; `description` says no decoder-level counter is carried and names the pump counters as what it is not.
4. `public struct PumpDropCounters: Equatable, Sendable` with the four counts, a **failable** initialiser refusing any negative count, and `value(for:)`.
5. `public enum DropCountAnswer: Equatable, Sendable` with `.counters(PumpDropCounters)` / `.absent(DecoderDropCountAbsence)`, plus `counters` and `absence` accessors.
6. `public func dropCountAnswer(for scope: DropCountScope, pump: PumpDropCounters) -> DropCountAnswer`.

## Tests

`files/DROPCOUNT-tests.swift`, **twelve** checks, `ALL_CHECKS_PASS n=12`:
S1 the decoder scope is the typed absence, S2 the pump scope carries its counters, S3 the absence names `outOfOrderDrops` and `nonFiniteDrops` as what it is not, S4 the decoder question never returns counters, S5 negative counts cannot be constructed, S6 an all-zero pump report is still carried, S7 a zero pump report and the decoder absence are different answers, S8 the scope raw values, S9 the four field names are `PumpStats`' own, S10 the accessors agree with the case, S11 `value(for:)` returns each counter by name, S12 the absence is the same value on every call.

**Desk check, measured (rule 64):** `DecoderDropCount.swift` alone on Linux Swift 6.0.3 - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`. `PlaybackCore.swift` is **not** in the desk module (it imports a module the export does not carry), so this proves the absence type and its rule, not that it compiles beside `PumpStats`; the lab's full-module build is the first place that happens, and the card's call-site step maps `PumpStats`' four fields into `PumpDropCounters`.

## Base

`5d90e4a7` with the new file absent. **Predicted base red:** every check naming `DropCountScope`, `PumpDropField`, `DecoderDropCountAbsence`, `PumpDropCounters`, `DropCountAnswer` or `dropCountAnswer` fails to compile, and **nothing that exists at the base** - `PumpStats` and its four counters - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -I .build -L .build -lGorAVPlaybackCore \
       DROPCOUNT-tests.swift -o .build/205-tests
LD_LIBRARY_PATH=.build ./.build/205-tests
```

The runner is compiled **without** `-parse-as-library`: it carries top-level checks and the counting epilogue.

## Definition of done

Return the new file whole, the test file whole, the call site that answers the decoder question with the absence and the pump question with the counters, and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `OBS-F09`.

**No `NOT_RUN (macOS)` line on this card:** the surface is pure values, measured on Linux.
