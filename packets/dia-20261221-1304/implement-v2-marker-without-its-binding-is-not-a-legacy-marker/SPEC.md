# implement-v2-marker-without-its-binding-is-not-a-legacy-marker

Project: middots. Kind: change.
Base: middots 6db9794

The base is middots main `39e0dd75` **with the lane commit `6db9794` on top**, not main alone: the card is cut against the lane
snapshot on the bridge at `snapshots/middots-lane1-6db9794`. The file the card reads is `wipe-recovery.js`, its digest in the payload, and the
patch must apply to exactly those bytes.

**Which landed card this completes.** None. The 1121 card changed the share-revocation surface; this card changes `compute()` in
`wipe-recovery.js`, the function that turns a stored marker into the page's status.

**Scope: this patch touches `wipe-recovery.js` only.**

**The ask, from the desk's read of the lane snapshot `wipe-recovery.js` (2026-12-21 13:04 +0300).**

| what | where |
| --- | --- |
| a disabled store | `:60` `if (markerInfo.store === 'disabled') return { status: 'disabled', marker: null };` |
| a malformed marker | `:63` `return { status: 'notice', marker: { v: 0, at: null } };` |
| a dismissed marker | `:64` `return { status: 'fact', marker: m };` |
| the binding test | `:65` `if (m.v === 2 && m.account) {` |
| a foreign binding | `:68` `return { status: 'notice', marker: m };` |
| the fall-through | `:70` `return { status: 'notice', marker: m }; // legacy v1 / unbound: notice-only for any account` |
| any field naming a lost binding | `unbound:` appears zero times in the file |

A version-2 marker carries the account binding it was written for. When that binding is missing - a marker written by a build whose
digest failed, a marker edited or truncated in storage - `:65` is false and the marker takes `:70`, the line that exists for legacy
version-1 markers. The page then answers `notice` for a v2 marker that was written to block, and nothing in the answer says the
binding was lost: two different facts, one answer. The fix is one line of discrimination and one field, not a new state machine.

The scan scope, named: `wipe-recovery.js` whole, 239 lines, its digest in the payload, searched for the six answers above (6) and any field
naming a lost binding (0). Nothing else was searched.

## What the change must do

One behaviour: a version-2 marker that has lost its account binding answers as its own fact - `notice` with `unbound: true` - while
a legacy version-1 marker keeps the plain `notice` it always had, a marker bound to this account still blocks, and a marker bound to
another account is still notice-only and is not reported as unbound. Seven checks measure the patched bytes (two read the source,
five run the extracted `compute()` against a stubbed digest) and four measure the pinned baseline.

**The red arms, and what each is evidence of.** `run.sh` enforces that a red arm fails exactly one check - its own - and passes the
other six:

| arm | kind | the one check it must fail |
| --- | --- | --- |
| `unbound-everywhere` | text | `legacy-v1-is-not-unbound` |
| `unbound-wrong-value` | payload | `v2-unbound-is-its-own-answer` |

The text arm names the case but puts it on every notice, so it moves a branch and only the legacy check sees it. The payload arm
keeps the branch and answers `unbound: false`, so only the runtime check on the value sees it. Neither is presented as more than it is.

## How the layers are separated

A source fact is the table above. The desk's acceptance is `bash run.sh`, which runs `node files/check.mjs`: four checks on the
pinned baseline, seven on the candidate, one green fixture and the two arms above. The runtime checks extract `compute()` from the
candidate bytes and drive it with a stubbed `crypto.subtle.digest` and a stubbed `token()`, so the binding comparison is real and no
browser module is imported. The lab's own tests are the runtime evidence for the rest of the file.

## What it must not break

`readMarker`, `writeMarker`, `probeStore`, `accountHash`, `refresh`, `guardStart`, `applied`, `unknown`, `receiptCheck`, the marker
payload shape (`{ v, kind, at, account, resumable }`), and every existing answer's `status` and `marker` field. The digest and its
input in `accountHash` (`:17`) do not change.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-v2-marker-without-its-binding-is-not-a-legacy-marker.patch`, applicable to the pinned
`wipe-recovery.js`, carrying the acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the
return's receipt line is prefixed `desk receipt:`.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `(digest in the payload)`, the acceptance tests named above, and one LEDGER row.
