# implement-one-client-version-token

Project: middots. Kind: change.
Base: middots 53bb8f1d

The ask, from the `align-the-conflict-banner-token` return (20 Dec): the client's import specifiers do not agree on one version
token - one reference carries a different suffix from the rest. Measured at middots main `53bb8f1d` (repository read 03:17
+0300): 52 import specifiers across `app.js` and `sync.js` carry `?v=`, 50 of them `20261219-dispatch-subreason-r1` and 2 of
them `20261220-prose-conflict-r1` - `app.js:12` (`conflict-banner.js`) and `sync.js:7` (`sync-conflict.js`). The token is a
cache key: two tokens for the same module is two module instances in one page, and one token for the whole client is the only
state in which the key means "this build".

| what | value |
| --- | --- |
| specifiers in `app.js` | 45, on lines 1-16, 39-55, 62-71, 1357, 1365 |
| specifiers in `sync.js` | 7, on lines 1-7 |
| the older token | 50 specifiers |
| the newer token | 2: `app.js:12`, `sync.js:7` |
| distinct module paths | 49 |
| modules imported from both files | 3: `sync-recovery.js`, `admin-transcribe-durability.js`, `pieces.js` |
| specifiers with no token | 0 |

The scan scope, named: the desk read both files whole at `53bb8f1d` (app.js 199,014 bytes, sync.js 40,167 bytes) and searched
them for `?v=` and for `'.js'` - every import specifier carries a token, the only `.js` text without one is a comment at
`sync.js:126`. The packet ships lines 1-71 and 1357-1365 of `app.js` and lines 1-7 of `sync.js`, which is where all 52
specifiers sit. Nothing outside these two files was searched; the modules they import were not read.

## What the change must do

1. All 52 import specifiers in `app.js` and `sync.js` carry the same version token, `20261220-prose-conflict-r1`. The token
   moves forward only: no specifier goes back to `20261219-dispatch-subreason-r1`.
2. No module path changes, and the 3 modules imported from both files carry that same token in both places, so each of them
   still loads once.
3. No line outside the 52 changes: each changed line differs only after its `?`.

## What it must not break

The 49 module paths and their 52 occurrences stay as they are; the two dynamic `import()` calls at `app.js:1357` and `:1365`
keep their shape and their `.then` chains; the import bindings (the names each specifier imports) are untouched; both files
still parse; and the page still boots from the same 52 specifiers.

Acceptance is measurable in three parts: one grep over both files returns exactly one version token, `20261220-prose-conflict-r1`,
on 52 specifiers (45 in `app.js`, 7 in `sync.js`); the 49 distinct module paths and their 52 occurrences are unchanged, and
`sync-recovery.js`, `admin-transcribe-durability.js` and `pieces.js` each carry that one token in both files; and the patch
touches only those 52 lines, changing nothing after the `?` but the token.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `53bb8f1d`, the acceptance tests named above, and one LEDGER row.
