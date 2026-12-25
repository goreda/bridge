# implement-shelf-load-distinguishes-a-missing-archive

Project: middots. Kind: change.
Base: middots a9bb2dfc

**Which landed card this completes, and which surface it changes.** It completes none of the read/safety cards on the tree: 0334
changed `share-ops.js`, 0402 `release-watch.js`, 0417 `admin-mailing.js`, the 0445 card `ui-presets.js`, the 0520 card `pieces.js`,
the 0531 card `sync-recovery.js` and the 0616 card `admin-shared.js`. This card changes `bridge.js` and nothing else.

**Scope: this patch touches `bridge.js` only.**

**The ask, from the desk's own read of middots main `a9bb2dfc` (07:01 +0300).** The shelf load reads two endpoints through one
helper: `read()` answers `null` for a 404 (`:63`) and throws for anything else (`:64`), and both reads are joined in one
`Promise.all` (`:67`). The only place a failure becomes visible is the single `.catch` at `:71`, which sets one note, `shelf
unavailable`. So a 404 on `archive` is indistinguishable from an empty archive: `bridgeShelf` falls back to `archive?.pieces ?? []`
(`:16`) and the page renders an empty shelf with no note at all. A 404 on `state` is the legitimate "no work yet" case, and the two
must not answer the same way. A load whose token changed is dropped silently at `:68`, which is correct and must stay silent.

| what | value |
| --- | --- |
| a 404 answers null | `:63` `if (r.status === 404) return null;` |
| any other failure throws | `:64` `throw new Error('shelf unavailable')` |
| the two reads are joined | `:67` `Promise.all([read('archive'), read('state')])` |
| a null archive renders empty | `:16` `newestFirst(archive?.pieces ?? [], ...)` |
| the one note | `:71` `setNote('shelf unavailable')` |
| the stale load is dropped | `:68` `if (!active || owner !== token()) return;` |
| no answer distinguishes the cases | `shelfLoadState` appears zero times |

The scan scope, named: `bridge.js` whole, 88 lines at `a9bb2dfc` (its digest in the payload), searched for reads of the shelf endpoints (2), the note the
load can set (1), fallbacks that treat a missing answer as empty (2) and any answer that distinguishes the cases (0). Nothing else
was searched.

## What the change must do

Three required behaviours, measured by a six-case witness:
1. a missing archive is reported to the reader, not rendered as an empty shelf;
2. a missing state stays a legitimate "no work yet" and does not raise the archive's error;
3. the note names which read failed, and a stale load (the token changed mid-flight) is still dropped without a note.

The six cases: archive 404 with state present; archive present with state 404; archive 500; state 500; both 404; token changed
between the read and the answer.

The report must also state, per behaviour, the case count that measured it, so a behaviour and its evidence are never confused.

## How the three layers are separated

A source fact is what the table above states, and both sides can check it. The lab's own run is the six-case witness in its own box
with node, which needs no install beyond the node the lab already has. There is no build step in this module, so no module graph is
involved; the desk's own acceptance is `bash run.sh` on the pinned bytes.

## What it must not break

`bridgeShelf`'s folder and piece mapping (`:8-34`); the 404-means-absent reading for `state`; the stale-load drop at `:68`; the note
element's `role="status"` contract at `:74`; and the audio `src` rewrite at `:28-32`.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `a9bb2dfc`, the acceptance tests named above, and one LEDGER row.
