# implement-cadence-window-is-one-clock

Project: gorav. Kind: change.
Base: gorav 052d96f6f

The bytes this card names are the vendored `Packages/gorav` tree on the bridge at
`snapshots/052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd`; the file the card reads is
`Sources/GorAVMetalPresenter/core/FrameCadence.swift`, sha256 `c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561`, and the patch must apply to exactly those bytes.

**This card replaces the desk's own 1349 cadence cut, which was not sent.** That cut filtered the pts deltas by walking the
interval cutoff (`cutoff`, taken from `firstCompleted` on the presenter clock) and adding source pts deltas onto it - two clocks
summed. It is right only for uninterrupted playback, and the case it was written for (a seek, a pause, a track change) is exactly
where it drifts: in a 30 s pause the wall clock moves 30 s and the pts does not, so the delta stays 30 s too long in the window.

**Who calls this today (rule 172).** `MetalPresenterTelemetry.swift` holds the cadence at `:62`, feeds it at `:67`, gates on its
window at `:75`, publishes its lines at `:76` and expires it at `:83`.

**Which landed card this completes.** It completes the 1349 cadence card if that card is ever landed: the same behaviour, on one
clock. No card adds a public enum case, so rule 171's caller scan does not apply.

**Scope: this patch touches `FrameCadence.swift` only.**

**The ask, from the desk's read of `FrameCadence.swift` at `052d96f6f` (2026-12-21 13:52 +0300).**

| what | where |
| --- | --- |
| the deltas | `:33` `private var ptsDeltas: [Double] = []` - durations with no time attached |
| where one is accepted | `:52-58` `ptsDeltas.append(d)` with `completed` in scope and not stored |
| the expiry | `:63-78` - it filters `intervalSamples` and the work samples and never looks at `ptsDeltas` |
| what the cadence is | `:89-94` the median of those untimed deltas |
| what the line prints | `:110-138` `win=` the window age, `cadence_src=pts`, `cadence_ms=` the median |
| the presenter clock | `:40-43` `issued`/`completed` are on `CACurrentMediaTime`; `pts` is the source presentation time |

The line divides the interval and work p95 by a cadence that has no window at all, and the only fix that can be right is one where
each delta is stored with the completion time it was accepted at and dropped against the same cutoff the intervals are dropped
against. That is what this card asks for; nothing about the interval or work path changes.

**Rule 173, stated plainly.** The surface this claim names is the number the line prints. The desk host has no Swift toolchain
(rule 9), so the desk cannot read it: the six desk checks below are structural and are **text arms** in rule 170's sense, and the
card does not present them as evidence of the printed value. The runtime witness is the lab's Linux Swift 6.0.3 run, and its test
must read `lines(now:)` across **two successive expiries with a gap** (feed, expire, a pause in the completed clock with no pts
movement, feed, expire) and assert the `cadence_ms` the line prints - not a private field.

## What the change must do

One behaviour: the pts window is walked on one clock - each delta carries the completion time it was accepted at, and `expire`
drops it by that time against the same cutoff - so a delta outside the window is not in the median the line prints, and a delta
inside it stays with its own value. Outside this card's region - the pts samples and the median the line prints - the interval walk is the one at
`ed616158`: card 1355 rewrites that walk on the same tree, so this card claims its own region and not the walk. The
accepted band, the sample floor and the line's format keep their bytes. Six desk checks measure the patched bytes and four measure the pinned baseline; the lab's test measures the printed line.

**The red arms, and what each is evidence of.** `run.sh` enforces that a red arm fails exactly one check - its own - and passes the
other five:

| arm | kind | the one check it must fail |
| --- | --- | --- |
| `keeps-everything` | text | `expiry-filters-on-the-completion-clock` |
| `stamps-a-literal` | payload | `each-delta-carries-its-completion` |

## How the layers are separated

A source fact is the table above. The desk's acceptance is `bash run.sh` on the pinned bytes - four checks on the baseline, six on
the candidate, one green fixture and the two arms above. The lab's run is the runtime evidence and it reads the printed line. The
card predicts no diagnostic text from that run.

## What it must not break

`windowSeconds`, the band constants, `minCadenceSamples`, `note`'s band test, the interval and work filtering, `windowAge`, `count`,
`p95`, `maximum`, and the exact line formats at `:110-138`.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-cadence-window-is-one-clock.patch`, applicable to the pinned `FrameCadence.swift`, carrying
the acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed
`desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561`, the acceptance tests named above, and one LEDGER row.
