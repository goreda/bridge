# Re-run of the two returns against the custody bytes - 2027-01-02 04:26 +03

The bytes, and where they came from: `goreda/returns-custody` at `c2a59f9`, directory
`originals/2026-12-21-1ns/`, as main reported them in custody with a CUSTODY row each. This desk did not clone
that repository (it has no product or custody clone); it ran the files it held, and measured every one of them
before running, so the run below is a run of bytes whose sha256 are these:

| file | bytes | sha256 |
| --- | --- | --- |
| `files/fixture/fixed/FrameCadence.swift` (1352) | 6.760 | `1697e8cb833339c00f21b2f5724a0b71896c7930f4d5e2368a8c54757505abf5` |
| `files/fixture/keeps-everything/FrameCadence.swift` (1352) | 6.755 | `b7450001b00b0fbab835ca62898b1e4b296943b5fb5f8fef1a216a182cb4d996` |
| `files/fixture/stamps-a-literal/FrameCadence.swift` (1352) | 6.752 | `ef158038dbc11e023d5f3f8840c391c4365c568b7aa20a6b0e5606051784e243` |
| `files/fixture/both-lines-share-a-count/FrameCadence.swift` (1353) | 6.291 | `6ae6838b7cf2c0b6e24e20bcba32e7396824083562e48dbfe9dac15fce8139d4` |
| `files/fixture/work-count-is-a-literal/FrameCadence.swift` (1353) | 6.263 | `f9b8f0cab04eef0b16006b83036e35da342a552009fac68b1753d590a49e35aa` |

They equal the digests the card's own `MANIFEST.tsv` declares and the digests custody carries, so a later reader
does not have to take "re-ran" on trust: the run is of these bytes or it is not a run.

## What the arms' 5/6 means, and it is not a partial pass

Each red arm is built to fail exactly ONE check - its own diagnosis - and to pass the other five. `5/6` is that
shape, not a remainder and not a check that cannot pass in this environment:

| card | arm | the one check it fails | kind |
| --- | --- | --- | --- |
| `implement-cadence-window-is-one-clock` | `keeps-everything` | `expiry-filters-on-the-completion-clock` | text arm |
| `implement-cadence-window-is-one-clock` | `stamps-a-literal` | `each-delta-carries-its-completion` | payload arm |
| `implement-work-line-counts-its-own-samples` | `both-lines-share-a-count` | `interval-line-keeps-its-own-count` | text arm |
| `implement-work-line-counts-its-own-samples` | `work-count-is-a-literal` | `work-line-prints-its-own-count` | payload arm |

`run.sh` prints it as `REVERSE <arm> [<kind> arm] RED on its own diagnosis only (<check>), the other 5 checks pass`.
An arm that failed any other check would be a broken arm, not a red one.

## What this run does not say
That anything is owed. Green proves the return is correct; it does not prove the delivery tree lacks the behaviour.
The tree check at `f2a104a87` decides that, and it is open.

## The two cards close as already-present - the wording, verbatim (gor lane, 2027-01-02 04:28)

> The behaviour is present in the delivery tree at f2a104a87 (`Sources/GorAVMetalPresenter/core/FrameCadence.swift`):
> the paired `ptsSamples` at :36, the append at :58, the completion-clock filter at :74 and `count` at :89. The
> sentence naming which line prints `count` was wrong: FRAME-WORK (:138-139) prints `workSamples.count`, the work
> clock; FRAME-INTERVAL (:130-131) prints `count`, the interval clock. The cards close as
> already-present-in-delivery-tree with that correction.

This wording is the source. The rows carry the same substance with one change and one only: the commit id is not
written in a published cell, because a hex token there is a `CELL_HEX` finding - the rule exists to stop commit ids
in the table. The row says "the delivery tree" and cites this file, where the commit is named in full. Nothing else
is softened.

The card text stays as authored (main, 2027-01-02 04:27): rewriting another lane's words is how a record starts
disagreeing with itself. The false sentence stays where it was written, and this record beside it says plainly what
the bytes are. Two places, one truth.
