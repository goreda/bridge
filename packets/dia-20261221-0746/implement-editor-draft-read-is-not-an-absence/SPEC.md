# implement-editor-draft-read-is-not-an-absence

Project: middots. Kind: change.
Base: middots 92beefc85b7218edb0feb09c5e18345e8f334cff

**Which landed card this completes, and which surface it changes.** It completes none of the read/safety cards on the tree: 0334
`share-ops.js`, 0402 `release-watch.js`, 0417 `admin-mailing.js`, 0445 `ui-presets.js`, 0520 `pieces.js`, 0531 `sync-recovery.js`,
0616 `admin-shared.js` and the 0701 card `bridge.js`. This card changes `admin-code.js` and nothing else.

**Scope: this patch touches `admin-code.js` only.**

**The ask, from the desk's own read of middots main `92beefc85b7218edb0feb09c5e18345e8f334cff` (07:46 +0300; ref corrected 09:19, digest unchanged).** The editor's `load()` reads the local draft slot
inside a `try` whose `catch` is empty (`:531`), so an unreadable slot leaves `local` at `null`, which is the same value the "no local
draft" case has. `:541` then falls back (`local ?? draftContent ?? baseRef.current`) and `:543` **writes the fallback value back into
the slot it just failed to read**. An owner whose local draft cannot be read therefore loses it: the unsaved text is replaced by the
server copy, silently, on the next load. The publish path repeats the same read (`:630`) and removes a slot that matches the fresh
file (`:631-632`), which is correct only when the read succeeded.

| what | value |
| --- | --- |
| the read that swallows | `:531` `try { local = localStorage.getItem(editorLocalKey(path)); } catch { }` |
| the precedence | `:541` `local ?? draftContent ?? baseRef.current` |
| the write over the slot | `:543` `localStorage.setItem(editorLocalKey(path), v)` |
| the second read | `:630`, same shape |
| the removal | `:631-632`, `local === fresh` then `removeItem` |
| no answer distinguishes the cases | `draftReadState` appears zero times |

The scan scope, named: `admin-code.js` whole, 865 lines at `92beefc85b7218edb0feb09c5e18345e8f334cff` (its digest in the payload), searched for reads of the draft slot (2), writes (2),
removals (1) and any answer that distinguishes an unreadable draft (0). Nothing else was searched.

## What the change must do

Three required behaviours, measured by a five-case witness:
1. an unreadable draft slot is reported, not treated as an absent draft;
2. the load path never writes over a slot it could not read - the bytes stay where they are and the editor shows the server copy
   without destroying them;
3. a readable draft keeps today's precedence (`local ?? draft ?? repo`) and today's removal rule at `:631-632`.

The five cases: the read throws; the read returns null; the read returns a string; the read returns a string equal to the server
copy; the write throws.

The report states, per behaviour, the case count that measured it.

## How the three layers are separated

A source fact is the table above, which both sides can check. The lab's own run is the five-case witness in its own box with node,
no install beyond node. There is no build step in this module, so no module graph is involved; the desk's acceptance is
`bash run.sh` on the pinned bytes.

## What it must not break

The precedence at `:541`; the draft/file fallback at `:533-537`; the dirty computation at `:544`; the publish path's removal rule
`:631-632`; `stashBackup` at `:640`; and the note text at `:643`.

## Requests carried with this card

Two earlier in2 returns reached the desk as prose and a bundle sha, with no bytes attached: `implement-shelf-load-distinguishes-a-missing-archive`
(bundle `(digest in the payload)`) and `implement-token-read-reports-its-failure`
(bundle `(digest in the payload)`). Attach both ZIPs with their shas when this card comes back. This is
not a re-do of either piece of work and it changes nothing in this card's acceptance - it is the bytes already produced, so the two receipts can
rest on a candidate instead of a declaration. If the bundles no longer exist, say so in the return and both receipts stand on declaration
permanently, with that reason in them.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate. A bundle named only by
a sha is not a candidate: bytes the desk cannot open are a declaration, and the desk records it as one.

**Deliverable.** One patch, `implement-editor-draft-read-is-not-an-absence.patch`, applicable to middots `92beefc85b7218edb0feb09c5e18345e8f334cff`, carrying the
acceptance tests named above and one LEDGER row; its name, byte count and sha256 travel with it in the return.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `92beefc85b7218edb0feb09c5e18345e8f334cff`, the acceptance tests named above, and one LEDGER row.
