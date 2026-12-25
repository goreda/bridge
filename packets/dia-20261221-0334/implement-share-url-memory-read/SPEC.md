# implement-share-url-memory-read

Project: middots. Kind: change.
Base: middots 53bb8f1d

The ask, from the desk's own read of middots main `53bb8f1d` (03:34 +0300), not from a lab verdict: the device's map of minted
share links (`:77` `middots-share-urls-v1`) is parsed unguarded at `:80` and every failure of that read answers `{}` at `:82`,
so a map that cannot be read and a map that holds nothing are the same answer. `rememberShareUrl` then writes the whole map back
at `:88` from that empty answer - one entry replaces whatever the device held - and its `catch` at `:89` swallows a full or
blocked storage, so the caller is told nothing either way. `recalledShareUrl` at `:92` answers "no link" for the same reason,
and `forgetShareUrl` at `:95-102` rewrites the map after a read that may have been a silent failure.

| what | value |
| --- | --- |
| the map key | `:77` `const URL_MEMORY_KEY = 'middots-share-urls-v1';` |
| the unguarded parse | `:80` `JSON.parse(localStorage.getItem(URL_MEMORY_KEY))` |
| the read's failure answer | `:82` `} catch { return {}; }` |
| the whole-map write | `:88` `localStorage.setItem(URL_MEMORY_KEY, JSON.stringify(m))` |
| the swallowed write failure | `:89` "storage full or blocked: re-copy is lost, minting still works" |
| the recall path | `:92` `readUrlMemory()[id]` |
| the forget path | `:100` the same whole-map write |

The scan scope, named: this one file, `share-ops.js`, 111 lines at `53bb8f1d`. The desk searched it for writes of the map (2:
`:88`, `:100`), reads of it (`:80`) and callers of `readUrlMemory` (3: `:86`, `:92`, `:97`). Nothing outside this file was
searched; the components that call `rememberShareUrl`, `recalledShareUrl` and `forgetShareUrl` are NOT_RUN on this side.

## What the change must do

1. A map that cannot be read is a state of its own: the read reports it instead of answering with an empty map, so a caller can
   tell "this device remembers nothing" from "this device's memory could not be read".
2. Nothing overwrites a map that could not be read: `rememberShareUrl` and `forgetShareUrl` leave the stored bytes exactly as
   they found them and report that they did not write.
3. A write that fails is reported to the caller instead of swallowed, and a write that succeeds still reports the key and the
   map it stored.

## What it must not break

The key `middots-share-urls-v1` (`:77`) and the map's shape (an object keyed by share id, values strings); `recalledShareUrl`
still returns the stored string for a readable map and still answers "no link" for an id that was never remembered; minting a
link still works on a device whose memory is unreadable or absent (the comment at `:73-76` says holding the middot mints a
fresh link); the key still never crosses the server; and `forgetShareUrl` on a readable map still removes exactly the one id and
leaves every other entry in place.

Acceptance is measurable in three parts: a corrupt map makes the read report unreadable, `recalledShareUrl` report unreadable
rather than "no link", and `rememberShareUrl` report that it did not store, with the stored bytes unchanged byte for byte; an
absent key reads as empty, `rememberShareUrl` stores and reports stored, and the map reads back with the new entry beside the
entries it already had; and a storage that refuses `setItem` makes `rememberShareUrl` and `forgetShareUrl` report that they did
not store, while `forgetShareUrl` on a readable map still removes exactly the one id.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `53bb8f1d`, the acceptance tests named above, and one LEDGER row.
