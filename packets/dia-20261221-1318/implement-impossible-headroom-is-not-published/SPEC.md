# implement-impossible-headroom-is-not-published

Project: gorav. Kind: change.
Base: gorav 052d96f6f

The bytes this card names are the vendored `Packages/gorav` tree on the bridge at
`snapshots/052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd`; the file the card reads is
`Sources/GorAVMetalPresenter/core/HDRSurfaceState.swift`, sha256 `252cc8a437f3aaa8681c842b8df5b47dd34a18d4f4b9ac9ea889ff2f989af6c3`, and the patch must apply to exactly those bytes.

**Which landed card this completes.** None. The hand-off card (`implement-late-handoff-is-a-recorded-violation`) changed
`NativeProbe.swift`; this card changes `HDRSurfaceStateProvider.publish` in `HDRSurfaceState.swift`, and no open card names that file.

**Scope: this patch touches `HDRSurfaceState.swift` only.**

**The ask, from the desk's read of `HDRSurfaceState.swift` at `052d96f6f` (2026-12-21 13:18 +0300).**

| what | where |
| --- | --- |
| the one headroom guard | `:137` `guard headroom.isFinite, headroom > 1.0 else { return nil }` inside `edr(revision:headroom:)` |
| the memberwise init | `:125` `public init(surfaceRevision: UInt64, kind: PresenterHDRSurfaceKind)` |
| what publish checks | `:219-241`: ordering and identity only |
| the two publish refusals | `:181-189` `regressedRevision`, `kindChangeAtSameRevision` |
| any check of a published headroom | the word `headroom` appears zero times inside `publish` |

`PresenterHDRSurfaceState.edr` is the only place the type's headroom invariant is enforced, and the memberwise init that builds the
same value is public. A caller that builds `.edrActive(headroom:)` itself - a Darwin presenter reading a screen value, a test, a
future adapter - hands the provider a state the type documents as impossible, and `publish` accepts it: ordering and identity are
checked, the value is not. `currentHDRSurfaceState` then reports an EDR surface with a headroom that is not finite or not above 1.0,
and the gor side has no way to tell it from a measured one.

The scan scope, named: `HDRSurfaceState.swift` whole, 242 lines, sha256 `252cc8a437f3aaa8681c842b8df5b47dd34a18d4f4b9ac9ea889ff2f989af6c3`, searched for the guard (1), the init (1), the
publish body (1), the two refusals (2) and any headroom check in publish (0). Nothing else was searched.

## What the change must do

One behaviour: `publish` refuses a state whose `edrActive` headroom the type's own invariant rejects, with a typed refusal that
carries the value it was handed, and leaves the published state unchanged; the factory's guard stays the one predicate, and every
existing refusal and the success path stay as they are. Six checks measure the patched bytes and four measure the pinned baseline.

**The red arms, and what each is evidence of.** `run.sh` enforces that a red arm fails exactly one check - its own - and passes the
other five:

| arm | kind | the one check it must fail |
| --- | --- | --- |
| `refusal-never-returned` | text | `the-guard-is-the-same-one` |
| `refusal-wrong-value` | payload | `refusal-carries-the-headroom` |

The text arm keeps the new refusal but tests a different predicate, so only the guard check sees it. The payload arm keeps the
predicate and returns `headroom: 0`, so only the value check sees it.

## How the layers are separated

A source fact is the table above. The desk host has no Swift toolchain (rule 9), so nothing here is compiled or run: the desk's
acceptance is `bash run.sh` on the pinned bytes - four checks on the baseline, six on the candidate, one green fixture and the two
arms above. The lab's own Linux Swift 6.0.3 run is the runtime evidence, and the card predicts no diagnostic text from it.

## What it must not break

`PresenterHDRScreenMetrics` and `derivedDrawableSize`; `PresenterHDRSurfaceState`'s four factories and their guards; the revisioned
read `currentHDRSurfaceState`; `publish`'s lock, its idempotent no-op, its two ordering refusals and the `.notNegotiated` sentinel
branch; and the frozen-seam mirror types.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-impossible-headroom-is-not-published.patch`, applicable to the pinned `HDRSurfaceState.swift`,
carrying the acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is
prefixed `desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `252cc8a437f3aaa8681c842b8df5b47dd34a18d4f4b9ac9ea889ff2f989af6c3`, the acceptance tests named above, and one LEDGER row.
