# implement-work-line-counts-its-own-samples

Project: gorav. Kind: change.
Base: gorav 052d96f6f

The bytes this card names are the vendored `Packages/gorav` tree on the bridge at
`snapshots/052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd`; the file the card reads is
`Sources/GorAVMetalPresenter/core/FrameCadence.swift`, sha256 `c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561`, and the patch must apply to exactly those bytes.

**Who calls this today (rule 172).** `MetalPresenterTelemetry.swift` holds the cadence at `:62`, feeds it at `:67`, gates on its
window at `:75`, publishes its lines at `:76` and expires it at `:83`; the lines it publishes are parsed by `frame_cadence_gate.py`
(the file's own doc comment names the parser).

**Which landed card this completes.** None. The cadence-window cards changed `expire` and the pts samples; this card changes one
format argument in `lines(now:)`. No public enum case is added, so rule 171's scan does not apply.

**Scope: this patch touches `FrameCadence.swift` only.**

**The ask, from the desk's read of `FrameCadence.swift` at `052d96f6f` (2026-12-21 13:53 +0300).**

| what | where |
| --- | --- |
| the published count | `:86` `public var count: Int { intervalSamples.count + (firstCompleted == nil ? 0 : 1) }` |
| the two sample sets | `:31-32` `intervalSamples` and `workSamples`, collected separately at `:46` and `:49` |
| the interval line | `:121-128`, `... win=%.1fs n=%d ...` with `age, count` |
| the work line | `:130-136`, the same `n=%d` and the same `age, count` |
| the gate | `:108-109` the doc comment: the lines are "formatted exactly as frame_cadence_gate.py parses them" |

Both lines print `n=count`, and `count` is the interval sample count. The FRAME-WORK line summarises `workSamples` - a different
set, one entry per present rather than one per completed-to-completed pair - so its `n=` is not the number of samples behind its own
p95 and max. A reader that weighs the line by `n` (the gate, or a person) is told the wrong population.

The scan scope, named: `FrameCadence.swift` whole, 139 lines, sha256 `c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561`, searched for the count property (1), the two sample
sets and their appends (3), the two format strings (2) and the gate reference (1). Nothing else was searched.

**Rule 173, stated plainly.** The surface this claim names is the printed `n=` in the FRAME-WORK line. The desk host has no Swift
toolchain (rule 9), so the six desk checks are structural and are **text arms** in rule 170's sense; the runtime witness is the lab's
Linux Swift 6.0.3 run, whose test must build a window where the two sets have different lengths, read the printed FRAME-WORK line and
assert its `n=` equals the number of work samples in the window.

## What the change must do

One behaviour: the FRAME-WORK line counts the work samples it summarises, while the FRAME-INTERVAL line keeps counting the interval
samples; the rest of both formats, the `count` property and the percentile helper keep their bytes, and the expiry
body is outside this card's region - card 1355 rewrites it on the same tree - so this card does not claim it. Six desk checks
measure the patched bytes and four measure the pinned baseline.

**The red arms, and what each is evidence of.** `run.sh` enforces that a red arm fails exactly one check - its own - and passes the
other five:

| arm | kind | the one check it must fail |
| --- | --- | --- |
| `both-lines-share-a-count` | text | `interval-line-keeps-its-own-count` |
| `work-count-is-a-literal` | payload | `work-line-prints-its-own-count` |

## How the layers are separated

A source fact is the table above. The desk's acceptance is `bash run.sh` on the pinned bytes - four checks on the baseline, six on
the candidate, one green fixture and the two arms above. The lab's run is the runtime evidence and it reads the printed line.

## What it must not break

`count`, `windowAge`, `note`, `expire`, `measuredCadence`, `p95`, `maximum`, and every other byte of both format strings.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-work-line-counts-its-own-samples.patch`, applicable to the pinned `FrameCadence.swift`,
carrying the acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is
prefixed `desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561`, the acceptance tests named above, and one LEDGER row.
