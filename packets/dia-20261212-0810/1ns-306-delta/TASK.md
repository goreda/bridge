# 306 (delta) - a refused video-source replacement says why, and the boolean answer stays

**Acceptance, one sentence:** a refusal that today answers one bare `false`/`nil` names its condition, and the existing signature keeps answering exactly what it answered before.

**This card is a delta, not a whole file.** `files/PlaybackCore.delta.patch` applies to `Sources/GorAVPlaybackCore/PlaybackCore.swift` at gorav main `4b651d8d` - `base=[product blob] lines=1690`. The base copy beside it is a record of the exact bytes the delta was cut against, not something to install.

```
hunks=2 removed=14 added=83 outside_region=0
```
Every removed line is a line of `replaceVideoSource` in the base file; the delta touches no other region. `patch -p1 --dry-run` on a tree holding that base: OK.

## Why

See the full reasoning in the bridge record of the earlier whole-file cut (`packets/` for the same card number). The defect and the refusal vocabulary are unchanged; what changed is the delivery form: this card carries only the lines it changes, so a base that moves cannot make it delete a guard or a fix that landed after the cut.

## Tests

`files/REPLACE-tests.swift` - unchanged from the earlier cut, and it compiles against the same signatures because the `Bool`/optional answer is preserved by a one-line delegation.

## Base check

`base=f257ee4d lines=1690` - if the line count at the tip does not match, the card is not cut.
