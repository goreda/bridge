# implement-hls-vod-refusal-witness

Project: gorav. Kind: change.
Base: gorav ac632b0278e7cb337b7882f6842d60e152d3e704

Repository: `goreda/gorav`, main, at `ac632b0278e7cb337b7882f6842d60e152d3e704`.

**Plan number: not assigned.** The line this card carries is: "plan number not assigned - the plan could not be read".

**Which landed card this completes.** It completes none: the HLS VOD prepare path and the playlist state machine have no test in the
tree today. This card adds the witness and changes no product behaviour.

**Scope: this patch adds the witness source and its test only. The `Package.swift` target line and product line are the desk's
work, not the lab's.** One card per manifest: two cards that each carry a manifest hunk force the desk to merge them, and last time
that produced 88 build errors. The packet carries a control script that compiles the witness against the product sources directly,
so the lab runs it without waiting for the desk.

**The ask, from gorav architecture's slice (relayed 06:16 +0300) and the desk's read of `goreda/gorav main` (06:23 +0300).**
`prepare()` refuses with named cases (`HLSVODSourceError` at `:10-11`) and the refusals are already in the file: `unsupportedFeature`
for a `BYTERANGE` line (`:92`), a `KEY` whose `METHOD` is not `NONE` (`:90`) and a `MAP` carrying `BYTERANGE` (`:95`);
`emptyPlaylist` at `:85`; `totalTooLarge` at `:110`. The playlist state machine counts failures at `:341-342` and resets on a
successful update at `:317`. Nothing in the tree asserts any of it.

| what | value |
| --- | --- |
| the error cases | `:10-11` `badURL, invalidText, unsupportedFeature, emptyPlaylist`, `totalTooLarge` |
| the BYTERANGE refusal | `:92` |
| the KEY METHOD refusal | `:90` |
| the MAP BYTERANGE refusal | `:95` |
| the empty playlist | `:85` |
| the size ceiling | `:110` |
| the failure counter | playlist `:341-342`, `failures > maxFailures` sets `state = "failed"` and answers nil |
| the success reset | playlist `:317` `failures = 0` |

The scan scope, named: both files whole, 190 and 362 lines at the base commit, searched for refusal cases (7), `unsupportedFeature`
throws (5), `emptyPlaylist` (1), `totalTooLarge` (1) and the playlist's failure counters (3). Nothing else was searched.

## What the change must do

Add `Sources/hls-vod-tests/main.swift` and the control script that compiles it against the product sources, pure Foundation with a
`URLProtocol` stub, no Mac, and assert:
1. `prepare()` answers its four refusals by name: `unsupportedFeature` for a `BYTERANGE` segment line, for a `KEY` whose `METHOD`
   is not `NONE`, and for a `MAP` carrying `BYTERANGE`; `emptyPlaylist`; and `totalTooLarge` at one byte over the ceiling;
2. a playlist that fails mid-list leaves zero files in the directory, asserted by counting what is there;
3. the playlist state machine: `fetchFailed` past `maxFailures` answers nil and sets `state == "failed"`, and a successful fetch
   resets the counter.

## What it must not break

Nothing in the product: neither product file is edited, and no manifest line is touched by this patch.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to the base above, the acceptance tests named above, and one LEDGER row.
