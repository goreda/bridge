# implement-late-handoff-is-a-recorded-violation

Project: gorav. Kind: change.
Base: gorav 052d96f6f

The bytes this card names are the vendored `Packages/gorav` tree on the bridge at
`snapshots/052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd`; the file the card reads is `Sources/GorAVNativeProbeKit/NativeProbe.swift`,
sha256 `189a8b7dc53029717fa6b9787a9d9cb11b06f3ea7801c759a7bc60fa39682d82`, and the patch must apply to exactly those bytes.

**Which landed card this completes.** None. The lease card (`implement-lease-acquire-refusal-names-its-reason`) changed
`LeaseTable.swift`; this card changes `FrameLeaseLedger.handedToPresenter` in `NativeProbe.swift`, and no open card names that file.

**Scope: this patch touches `NativeProbe.swift` only.**

**The ask, from the desk's read of `NativeProbe.swift` at `052d96f6f` (2026-12-21 13:04 +0300).**

| what | where |
| --- | --- |
| the hand-off | `:63-67` `handedToPresenter(_:session:)` |
| its only transition | `:66` `if stages[k] == .allocated { stages[k] = .handedToPresenter }` |
| what it does otherwise | nothing: no `else`, no violation, no list |
| the release path's shape | `:73-81`, `released` records `violationCount += 1`, the session count and a capped list |
| the violation lists | `:53-55`, each capped at 64 while `violationCount` stays exact |
| any field naming a late hand-off | `lateHandoffList` appears zero times |

A hand-off that arrives in a stage that cannot accept it - the lease was already handed, already marked for discard, already
released, or never allocated - is dropped in silence. Every other illegal transition in this ledger is counted and listed; this one
is the gap, and the ledger's own doc comment (`:40-44`) says only `released` closes a lease and that violations are recorded.

The scan scope, named: `NativeProbe.swift` whole, 181 lines, sha256 `189a8b7dc53029717fa6b9787a9d9cb11b06f3ea7801c759a7bc60fa39682d82`, searched for the hand-off body (1), its transition (1),
the release path (1), the lists (3) and any field naming a late hand-off (0). Nothing else was searched.

## What the change must do

One behaviour: a hand-off that cannot advance the stage is recorded - counted, attributed to its session, and listed with the handle
it was handed - while an allocated lease still advances exactly as before and the release path is untouched. Six checks measure the
patched bytes and four measure the pinned baseline.

**The red arms, and what each is evidence of.** `run.sh` enforces that a red arm fails exactly one check - its own - and passes the
other five:

| arm | kind | the one check it must fail |
| --- | --- | --- |
| `handoff-not-counted` | text | `handoff-still-advances-from-allocated` |
| `handoff-wrong-value` | payload | `handoff-carries-the-handle` |

The text arm moves the branch, so only the advance check sees it. The payload arm keeps the branch and lists `0` instead of the
handle, so only the value check sees it.

## How the layers are separated

A source fact is the table above. The desk host has no Swift toolchain (rule 9), so nothing here is compiled or run: the desk's
acceptance is `bash run.sh` on the pinned bytes - four checks on the baseline, six on the candidate, one green fixture and the two
arms above. The lab's own Linux Swift 6.0.3 run is the runtime evidence, and the card predicts no diagnostic text from it.

## What it must not break

`SessionInterruptSlot` and its lock discipline; `allocated`, `discardRequested`, `released`, `noteDoubleRelease`, `stage`, and the
`Stage` enum; the 64-entry cap and the exact `violationCount`; and the rule that `handedToPresenter` still takes the same lock the
old body took.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-late-handoff-is-a-recorded-violation.patch`, applicable to the pinned `NativeProbe.swift`,
carrying the acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is
prefixed `desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `189a8b7dc53029717fa6b9787a9d9cb11b06f3ea7801c759a7bc60fa39682d82`, the acceptance tests named above, and one LEDGER row.
