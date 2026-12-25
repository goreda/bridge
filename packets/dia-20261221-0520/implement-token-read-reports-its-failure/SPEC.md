# implement-token-read-reports-its-failure

Project: middots. Kind: change.
Base: middots a9bb2dfc

**Which landed card this completes, and which surface it changes.** It completes none of the read/safety cards on the tree: 0334
changed `share-ops.js`'s share-URL memory, 0402 changed `release-watch.js`'s reload guard, 0417 changed `admin-mailing.js`'s save
and read paths, and the 0445 card changed `ui-presets.js`'s fold migration. This card changes `pieces.js` and nothing else.

**Scope: this patch touches `pieces.js` only.** The three call sites below are inside that file, so they are patch targets, not
evidence: `deletePrivate` at `:94-96`, `loadPrivate` at `:118-120`, and the mid-flight comparison at `:135`. Any file outside
`pieces.js` is out of scope, and a caller adaptation outside this file is the desk's work after this card.

**The ask, from the desk's own read of middots main `a9bb2dfc` (05:20 +0300).** `token$1()` answers `''` for two different
situations: a token that is not stored (`:35`, `?? ''`) and a storage read that throws (`:37`). All three call sites read `''` as
"not joined", so a browser that has joined but whose storage read fails is told to join again (`:96`), and its private shelf
silently stays the public one (`:120` returns false and nothing loads). Nothing in the file distinguishes the two cases.

| what | value |
| --- | --- |
| the token key | `:32` `middots-sync-token` |
| the guarded read | `:34-35` `try { return localStorage.getItem(TOKEN_KEY$1) ?? ''; }` |
| a read that throws | `:36-38` `catch { return ''; }` |
| the three call sites | `:95` deletePrivate, `:119` loadPrivate, `:135` mid-flight comparison |
| what an empty answer means today | `:96` `throw new Error('join a code before deleting')`, `:120` `return false` |
| the read function passed to the audio loader | `:45` `makeAudioLoader({ baseUrl: SYNC_URL, token: token$1 })` |
| the file never writes the key | no `setItem`, no `removeItem` in 158 lines |
| no answer distinguishes the two cases | `tokenReadFailed` appears zero times |

The scan scope, named: `pieces.js` whole, 158 lines at `a9bb2dfc` (its digest in the payload),
searched for reads of the token key (1), call sites of the read (3), writes of the key (0) and any answer that distinguishes the
cases (0). Nothing outside this file was searched; the screens that would show a status are NOT_RUN on this side.

## What the change must do

1. `token$1()` keeps its signature and its answer: a string, still `''` when no token is stored, so a caller that only wants the
   value behaves exactly as today, and the audio loader keeps receiving the function at `:45`.
2. The read's failure travels on a second, source-local export: `tokenReadFailed()`, answering true when the last read threw and
   false after a read that did not. It is a plain module export, not a field added to `PIECES` and not a second enum type.
3. The three call sites stop treating `''` as "not joined". `deletePrivate` (`:95-96`): when the read failed, the error it throws
   names the unreadable storage and does not carry the join message, and no request is made. `loadPrivate` (`:119-120`): when the
   read failed, it answers false without asking the network and without touching `PIECES`, so a private shelf already loaded stays
   loaded. The mid-flight comparison (`:135`) still discards a load whose token changed, and a failed read there discards it too.
4. The stored value is never altered, cleared, moved or logged: this change reports, it does not repair. `localStorage` access
   stays inside the same try, and the key name stays `middots-sync-token`.

## What it must not break

`''` for an absent token (`:35`); the join message for a genuinely absent token (`:96`); `loadPrivate`'s answer for an absent token
(`:120`); the cache key `privateLoad` and its reuse at `:121`; the mid-flight comparison at `:135`; the public shelf load at
`:29-31`; the audio loader at `:45`; and the file still writing no storage of any kind.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `a9bb2dfc`, the acceptance tests named above, and one LEDGER row.
