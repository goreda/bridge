# implement-recovery-read-reports-a-corrupt-record

Project: middots. Kind: change.
Base: middots a9bb2dfc

**Which landed card this completes, and which surface it changes.** It completes none of the read/safety cards on the tree: 0334
changed `share-ops.js`, 0402 changed `release-watch.js`, 0417 changed `admin-mailing.js`, the 0445 card changed `ui-presets.js` and
the 0520 card changes `pieces.js`. This card changes `sync-recovery.js` and nothing else.

**Scope: this patch touches `sync-recovery.js` only.** The read, the save path and the drop path below are all inside that file,
so they are patch targets. Any file outside it is out of scope, and adapting a caller is the desk's work after this card.

**The ask, from the desk's own read of middots main `a9bb2dfc` (05:30 +0300).** `read()` answers `[]` for three different
situations: nothing is stored, the stored value does not parse (`:8` `catch { return []; }`), and the stored value parses to
something that is not an array (`:8` `Array.isArray(value) ? value : []`). Both writers read first and then write the whole list
back (`:29` and `:31` in `saveRecovery`, `:41` in `dropRecovery`), so an unreadable record is not merely unreadable: the next save
or drop replaces it with a list built from `[]`, and the clashed text it held is gone. Nothing in the file reports it. The file's
own contract says the store is bounded and can fail (`:2-4`) and that the fallback path adds no key (`:16`); it does not say a
failed read destroys what was there.

| what | value |
| --- | --- |
| the key | `:6` `middots-recovery` |
| the read | `:8` one expression, `try` around `JSON.parse` |
| a parse that throws | `:8` `catch { return []; }` |
| a value that is not an array | `:8` `Array.isArray(value) ? value : []` |
| the save path | `:29` `read()`, `:31` `write(list)` |
| the drop path | `:41` `read()`, then `write(list)` |
| the write | `:11` one key, one `setItem(KEY, ...)`, readback compared |
| the in-memory fallback | `:18-19`, `:32-35` |
| no answer distinguishes the cases | `lastRecoveryRead` appears zero times |

The scan scope, named: this file whole, 132 lines at `a9bb2dfc` (its digest in the payload), searched for reads of the key (1), writes of the key (1),
paths that read before they write (2) and any answer that distinguishes the cases (0). Nothing outside this file was searched.

## What the change must do

1. `read()` keeps answering an array, still `[]` when nothing is stored, so every caller that only wants the list behaves as today.
2. The read's outcome travels on a second, source-local export: `lastRecoveryRead()`, answering `records`, `absent`, `unreadable`
   or `not-a-list` for the last read. A plain module export, not a field on the list and not a second enum type.
3. A record that cannot be read is never overwritten: `saveRecovery` and `dropRecovery` answer `false` instead of writing, so the
   stored bytes stay exactly where they are and a later readable state can still recover them. `saveRecovery` still puts the new
   entry in the in-memory fallback, as it already does when the write fails (`:32-35`), so nothing the caller handed over is lost.
4. No new storage key, no logging, no network: the contract at `:2-4` and the no-new-key rule at `:16` still hold.

## What it must not break

The cap of six (`:7`, `:10`); the oldest-dropped-first order (`:10`); the readback comparison (`:11`); the fallback path (`:18-19`,
`:32-35`); `listRecovery()` (`:40`) and `piecesOf` (`:39`); the single-key write (`:11`); and the note path from `:45` on.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `a9bb2dfc`, the acceptance tests named above, and one LEDGER row.
