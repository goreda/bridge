# implement-interval-walk-starts-at-the-window-edge

Project: gorav. Kind: change.
Base: gorav 052d96f6f

The file this card reads is `Sources/GorAVMetalPresenter/core/FrameCadence.swift`, sha256 `c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561`, 139 lines; the patch must apply to exactly those bytes.

**Who calls this today (rule 172).** `MetalPresenterTelemetry.swift` holds the cadence at `:62`, feeds it at `:67`, gates on its window at `:75`, publishes the two lines at `:76` and calls `expire(now:)` at `:83`; `frame_cadence_gate.py` parses the lines. `expire` runs on every published frame window, so this is a product change.

**Which cards it sits beside.** `implement-work-line-counts-its-own-samples` (this desk, same day) changes the FRAME-WORK count at `:130-136`; `implement-cadence-window-is-one-clock` (with the lab) adds the pts filter after the work pruning at `:75-78`. This card is `:65-74`, the interval walk only. The ranges are disjoint, and the desk replayed this change on that card's post-image: the replaced block is still there unchanged, so either order applies.

**The ask, from the desk's read of `FrameCadence.swift` at `052d96f6f`.**

| what | where |
| --- | --- |
| the guard | `:64` `guard let first = firstCompleted, now - first > Self.windowSeconds` |
| the walk's origin | `:69` `var walked = first`, the session's first present |
| the cutoff | `:65` `let cutoff = now - Self.windowSeconds`, compared at `:72` |
| the retained set | `:68-74` `keepIntervals` |
| the work pruning | `:75-77` `workSamples.suffix(intervalSamples.count + 1)` |

`intervalSamples` holds only what the previous expiry retained, so after the first expiry the list no longer begins at `firstCompleted`, while the walk still starts there and spends its budget on seconds the retained samples do not cover. On 1 Hz presents: the second expiry keeps 61 of the window's 60 samples, the third keeps 2 of 60, and at the fourth the retained deltas sum to 62 s against a 180 s cutoff, so the list empties and `lines(now:)` returns a nil interval line. The FRAME-INTERVAL line stops being published on a session that is still presenting.

**Rule 173 and 174, stated plainly.** The surface the claim names is the printed FRAME-INTERVAL line. The desk host has no Swift toolchain, so it cannot run `lines(now:)`: every desk check is a text arm (rule 170) reading the shape of the walk in the source. The claim stops there - the walk counts back from the newest interval and stops at the window, with the guard and the work pruning untouched - and the consequence above is the lab's to measure: its test must call `lines(now:)` across three consecutive expiries on 1 Hz presents and assert the interval line is still published with n at or near the window's sample count, and then call it after a gap of a full window (90 s) and assert the interval line is not published at all. That outcome is outside this card's observation and is named here as the lab's.

## What the change must do

One behaviour: the interval window is measured on the samples themselves, walking back from the newest, with no origin clock.

**The contract this card chooses, named.** A gap of a full window or more between the newest completion and `now` leaves no
interval in the window: the budget starts at `now - lastCompleted`, and when that alone has spent the window the walk does not
run at all, so no stale interval is appended and no n is printed from a window that holds nothing. Anything shorter is counted
against the budget, and the interval that straddles the edge is kept once.

Seven desk checks measure the patched bytes and four the pinned baseline.

**The red arms, and what each is evidence of.** `run.sh` requires exactly one FAIL per arm, its own check:

| arm | kind | the one check it must fail |
| --- | --- | --- |
| `walk-keeps-everything` | text | `walk-stops-when-the-window-is-full` |
| `walk-returns-newest-first` | payload | `the-order-is-restored` |
| `gap-guard-removed` | payload | `a-full-window-gap-keeps-nothing` |

## What it must not break

The guard at `:64`, `count`, `windowAge`, `measuredCadence`, `p95`, `maximum`, the work pruning at `:75-77`, and every byte of both format strings.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-interval-walk-starts-at-the-window-edge.patch`, applicable to the pinned `FrameCadence.swift`, carrying the acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed `desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561`, the acceptance tests named above, and one LEDGER row.
