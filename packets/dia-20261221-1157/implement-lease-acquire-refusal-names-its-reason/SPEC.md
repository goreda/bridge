# implement-lease-acquire-refusal-names-its-reason

Project: gorav. Kind: change.
Base: gorav 052d96f6f

The bytes this card names are the vendored `Packages/gorav` tree on the bridge at
`snapshots/052d96f6f7af2e5bc0e9e7426cb19fdfbcf658fd`; the file the card reads is `Sources/GorAVNativeProbeKit/LeaseTable.swift`,
sha256 `abdc3c430cc6dacbe24c22ac4bd87ad504c27b06736f6d6c913c005a69438925`, and the patch must apply to exactly those bytes.

**Which landed card this completes.** None. The audio-selection card (`implement-audio-selection-wiring-receipt`) changed
`AudioLegPlan.swift`; this card changes `GorAVNativeProbeKit/LeaseTable.swift` only, and no open card names that file.

**Scope: this patch touches `LeaseTable.swift` only.**

**The ask, from the desk's read of `LeaseTable.swift` at `052d96f6f` (2026-12-21 11:57 +0300).**

| what | where |
| --- | --- |
| negative byte count | `:37` `guard bytes >= 0 else { return false }` |
| duplicate handle | `:38` `guard entries[handle] == nil else { return false }` |
| byte-counter overflow | `:40-41` `addingReportingOverflow` then `if overflow { entries.removeValue(forKey: handle); return false }` |
| the success path | `:42-44` `outstandingBytes = sum`, the high-water mark, `return true` |
| transfer of an unknown handle | `:50` `guard var e = entries[handle] else { return false }` |
| release of an unknown handle | `:58` `guard let e = entries.removeValue(forKey: handle) else { return false }` |
| any type naming a reason | `LeaseAcquireRefusal` appears zero times; the file carries no `Result<` |

One `false` answers three different facts: a caller that breaks the byte contract, a caller that acquires the same handle twice,
and a real capacity overflow all read the same, and the handle that was refused is not carried. The table's own doc comment
(`:6-10`) says a leak "is recorded, never silently dropped"; a refused acquire is dropped silently today.

The scan scope, named: `LeaseTable.swift` whole, 83 lines, sha256 `abdc3c430cc6dacbe24c22ac4bd87ad504c27b06736f6d6c913c005a69438925`, searched for the three refusals (3), the success path (3),
the two unknown-handle guards (2) and any type naming a reason (0). Nothing else was searched.

## What the change must do

One behaviour: a refused acquire answers with a typed reason that carries the handle, each of the three refusals keeps its own
case, the overflow still drops the entry it just made, and the shipped `Bool` acquire stays for the callers that ship today with its
success path unchanged. Ten checks measure the patched bytes and four measure the pinned baseline.

**A refusal that carries a value is measured on the value, not on the words.** Three of the ten checks read the argument expression
of each refusal call: the negative-bytes and overflow refusals must pass `handle: handle` and `bytes: bytes`, and the duplicate-handle
refusal must pass `handle: handle`. A candidate that answers the right case with a literal (`bytes: 0`, `handle: 0`) fails that
check. The limit is stated plainly: the desk reads the argument expression from the source, so this is evidence about what the code
passes on, and the runtime witness for the value a caller receives is the lab's own Swift run.

**Five red arms, each isolated, and each labelled by what it is evidence of.** `run.sh` enforces that a red arm fails exactly one
check - its own - and passes the other nine:

| arm | kind | the one check it must fail |
| --- | --- | --- |
| `negative-bytes-only` | text | `negative-bytes-is-its-own-case` |
| `duplicate-handle-only` | text | `duplicate-handle-is-its-own-case` |
| `overflow-only` | text | `overflow-is-its-own-case` |
| `negative-bytes-payload-only` | payload | `negative-bytes-carries-its-arguments` |
| `duplicate-handle-payload-only` | payload | `duplicate-handle-carries-its-argument` |

The three text arms move only a case name, so by construction they can only break that case's check; they are evidence that the
case checks are wired, not that a payload is carried. The two payload arms move only a value and are the evidence for the payload
checks. Neither kind is presented as more than it is.

## How the layers are separated

A source fact is the table above. The desk host has no Swift toolchain (rule 9), so nothing here is compiled or run: the desk's
acceptance is `bash run.sh` on the pinned bytes - four checks on the baseline, ten on the candidate, one green fixture, and the five
isolated red arms above. The lab's own Linux Swift 6.0.3 run is the runtime evidence. The card predicts no diagnostic text from
that run.

## What it must not break

`acquire`'s signature and its `@discardableResult`; `transfer`, `release`, `entry`, `removeAll`, `leakedHandles`, `outstandingCount`,
`currentOutstandingBytes`, `maxOutstandingBytes`; the entry removed on overflow before the refusal is returned; and the lock
discipline - every new path takes the same lock the old one did.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate. A bundle named only by
a sha is not a candidate: bytes the desk cannot open are a declaration, and the desk records it as one.

**Deliverable.** One patch, `implement-lease-acquire-refusal-names-its-reason.patch`, applicable to the pinned `LeaseTable.swift`,
carrying the acceptance tests named above and one LEDGER row; its name, byte count and sha256 travel with it in the return.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `abdc3c430cc6dacbe24c22ac4bd87ad504c27b06736f6d6c913c005a69438925`, the acceptance tests named above, and one LEDGER row.
