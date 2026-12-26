# 308 (delta) - a persisted manual look that cannot be read says why

**Acceptance, one sentence:** a refusal that today answers one bare `false`/`nil` names its condition, and the existing signature keeps answering exactly what it answered before.

**This card is a delta, not a whole file.** `files/PhotonAdmission.delta.patch` applies to `Sources/GorAVPlaybackCore/PhotonAdmission.swift` at gorav main `4b651d8d` - `base=[product blob] lines=434`. The base copy beside it is a record of the exact bytes the delta was cut against, not something to install.

```
hunks=1 removed=6 added=50 outside_region=0
```
Every removed line is a line of `decodeLook` in the base file; the delta touches no other region. `patch -p1 --dry-run` on a tree holding that base: OK.

**One line about a line this card does not touch:** upstream changed the allocation in this function from `var end = ...` to `let end = ...` between `1351be55` and `4b651d8d`. The delta is written against `let end` and does not touch it; an earlier whole-file copy of this card carried `var end` and would have reverted that change.

## Why

See the full reasoning in the bridge record of the earlier whole-file cut (`packets/` for the same card number). The defect and the refusal vocabulary are unchanged; what changed is the delivery form: this card carries only the lines it changes, so a base that moves cannot make it delete a guard or a fix that landed after the cut.

## Tests

`files/LOOK-tests.swift` - unchanged from the earlier cut, and it compiles against the same signatures because the `Bool`/optional answer is preserved by a one-line delegation.

## Base check

`base=ad4d4137 lines=434` - if the line count at the tip does not match, the card is not cut.
