# implement-cadence-window-expires-its-pts-deltas

Project: gorav. Kind: change.
Base: gorav 052d96f6f

The bytes this card names are the vendored `Packages/gorav` tree on the bridge at
`snapshots/052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd`; the file the card reads is
`Sources/GorAVMetalPresenter/core/FrameCadence.swift`, sha256 `c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561`, and the patch must apply to exactly those bytes.

**Who calls this today (rule 172).** `MetalPresenterTelemetry.swift` holds the cadence at `:62` (`private static var frameCadence =
FrameCadence()`), feeds it at `:67` (`frameCadence.note(issued:completed:pts:)`), gates on its window at `:75`, publishes its lines at
`:76` and expires it at `:83` (`frameCadence.expire(now: now)`). The change is reachable from the presenter's own telemetry path.

**Which landed card this completes.** None. The 1318 card changed `HDRSurfaceState.swift`; this one changes `expire(now:)` in
`FrameCadence.swift`. No card adds a public enum case, so rule 171's caller scan does not apply.

**Scope: this patch touches `FrameCadence.swift` only.**

**The ask, from the desk's read of `FrameCadence.swift` at `052d96f6f` (2026-12-21 13:49 +0300).**

| what | where |
| --- | --- |
| the window | `:21` `public static let windowSeconds: Double = 60` |
| the expiry | `:63-78` `expire(now:)` |
| what it expires | `:74` `intervalSamples = keepIntervals`, `:75-77` the work samples |
| what it does not | `ptsDeltas` is never filtered: its only assignment is the declaration at `:33` |
| what the cadence is measured from | `:89-94` `measuredCadence()` = median of `ptsDeltas` |
| what the line claims | `:110-138` `lines(now:)` prints `win=<windowAge>` and `cadence_src=pts` |
| the note path | `:52-58` `ptsDeltas.append(d)` for every usable delta |

The line says `win=` the window age and `cadence_src=pts`, and the cadence it divides by is the median of every pts delta the session
ever produced, because `expire` filters the interval and work samples and leaves `ptsDeltas` alone. After a seek, a pause or a track
change the published ratio is computed against a cadence from before the change, inside a line that claims a one-minute window.

The scan scope, named: `FrameCadence.swift` whole, 139 lines, sha256 `c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561`, searched for the window (1), the expiry (1), the pts
delta list and its one assignment (2), the median (1) and the line's claims (2). The caller scan covers the package tree only (539
files); the app tree is not on the bridge and is not counted as clean.

## What the change must do

One behaviour: the window that the line claims reaches the pts deltas the cadence is measured from - a delta older than the cutoff is
dropped by `expire` - while the deltas inside the window are kept with their own values, the interval and work expiry is unchanged,
and `note`, `measuredCadence` and the sample floor are untouched. Six checks measure the patched bytes and four measure the pinned
baseline.

**The red arms, and what each is evidence of.** `run.sh` enforces that a red arm fails exactly one check - its own - and passes the
other five:

| arm | kind | the one check it must fail |
| --- | --- | --- |
| `clears-the-deltas` | text | `expiry-keeps-the-window` |
| `keeps-zero-values` | payload | `expiry-keeps-the-values` |

The text arm keeps a filter but with no cutoff, so every delta is kept and only the window check sees it. The payload arm keeps the
cutoff and appends `0`, so the count looks right and only the value check sees it.

## How the layers are separated

A source fact is the table above. The desk host has no Swift toolchain (rule 9), so nothing here is compiled or run: the desk's
acceptance is `bash run.sh` on the pinned bytes - four checks on the baseline, six on the candidate, one green fixture and the two
arms above. The lab's own Linux Swift 6.0.3 run is the runtime evidence, and the card predicts no diagnostic text from it.

## What it must not break

`windowSeconds`, `minCadenceSeconds`, `maxCadenceSeconds`, `minCadenceSamples`, `note(issued:completed:pts:)`, `expire(now:)`'s
interval and work filtering, `windowAge(now:)`, `count`, `measuredCadence()`, `p95`, `maximum`, and the exact line formats at
`:110-138`.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-cadence-window-expires-its-pts-deltas.patch`, applicable to the pinned `FrameCadence.swift`,
carrying the acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is
prefixed `desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561`, the acceptance tests named above, and one LEDGER row.
